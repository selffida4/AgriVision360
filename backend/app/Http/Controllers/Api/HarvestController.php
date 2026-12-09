<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\HarvestRequest;
use App\Http\Resources\HarvestResource;
use App\Models\Farm;
use App\Models\Harvest;
use App\Services\FarmHierarchy;
use App\Services\HarvestStock;
use Brick\Math\BigDecimal;
use Illuminate\Support\Facades\DB;

class HarvestController
{
    public function __construct(private FarmHierarchy $hierarchy, private HarvestStock $stock) {}

    public function read(Farm $farm, int $field, int $cycle, ?int $harvest = null)
    {
        $parent = $farm->fields()->findOrFail($field);
        $crop = $parent->cycles()->findOrFail($cycle);
        $editable = ! $farm->archived_at && ! $parent->archived_at && HarvestStock::editable($crop);
        $query = Harvest::where('crop_cycle_id', $cycle)->withSum(['losses as lost_kg' => fn ($q) => $q->whereNull('reversed_at')], 'quantity_kg');
        $context = ['crop' => $crop->crop, 'editable' => $editable];
        if ($harvest !== null) {
            $record = $query->findOrFail($harvest);
            $history = DB::table('record_corrections')->where('record_type', 'harvest')->where('record_id', $harvest)
                ->orderByDesc('id')->get(['created_at', 'before_values', 'after_values'])->map(fn ($row) => [
                    'at' => $row->created_at, 'before_kg' => json_decode($row->before_values, true)['quantity_kg'],
                    'after_kg' => json_decode($row->after_values, true)['quantity_kg'],
                ]);

            return (new HarvestResource($record))->additional($context + ['corrections' => $history]);
        }

        return HarvestResource::collection($query->orderByDesc('harvest_date')->orderByDesc('id')->paginate(25))
            ->additional($context + ['balance' => $this->stock->cycle($cycle)]);
    }

    public function save(HarvestRequest $request, Farm $farm, int $field, int $cycle, ?int $harvest = null)
    {
        $values = $request->values();

        return $this->hierarchy->write($request->user(), $farm, $field, function ($locked, $parent) use ($cycle, $harvest, $request, $values) {
            $crop = $parent->cycles()->lockForUpdate()->findOrFail($cycle);
            $query = Harvest::where('crop_cycle_id', $crop->id);
            $hash = hash('sha256', json_encode($values, JSON_THROW_ON_ERROR));
            if ($harvest === null) {
                $previous = $query->where('submission_key', $request->validated('submission_key'))->first();
                if ($previous) {
                    return hash_equals($previous->submission_hash, $hash)
                        ? new HarvestResource($previous) : response()->json(['code' => 'submission_changed'], 409);
                }
            }
            if (! HarvestStock::editable($crop)) {
                return response()->json(['code' => 'archived_read_only'], 409);
            }
            if ($harvest === null) {
                $record = (new Harvest)->forceFill($values + [
                    'crop_cycle_id' => $cycle, 'submission_key' => $request->validated('submission_key'), 'submission_hash' => $hash,
                ]);
            } else {
                $record = $query->lockForUpdate()->findOrFail($harvest);
                if ($record->version !== (int) $request->validated('version')) {
                    return response()->json(['code' => 'stale_version'], 409);
                }
                $balance = $this->stock->batch($record);
                if (BigDecimal::of($values['quantity_kg'])->isLessThan(BigDecimal::of($balance['loss_kg'])->plus($balance['reserved_kg'])->plus($balance['sold_kg']))) {
                    return response()->json(['code' => 'insufficient_stock'], 409);
                }
                DB::table('record_corrections')->insert([
                    'actor_id' => $request->user()->id, 'record_type' => 'harvest', 'record_id' => $record->id,
                    'before_values' => json_encode($record->only(array_keys($values)), JSON_THROW_ON_ERROR),
                    'after_values' => json_encode($values, JSON_THROW_ON_ERROR), 'created_at' => now(),
                ]);
                $record->forceFill($values + ['version' => $record->version + 1]);
            }
            $record->save();

            return (new HarvestResource($record->refresh()))->response()->setStatusCode($harvest === null ? 201 : 200);
        });
    }
}
