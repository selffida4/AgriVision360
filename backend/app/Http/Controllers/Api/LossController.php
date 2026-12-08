<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\LossRequest;
use App\Models\Farm;
use App\Models\Harvest;
use App\Models\HarvestLoss;
use App\Services\FarmHierarchy;
use App\Services\HarvestStock;
use Brick\Math\BigDecimal;
use Illuminate\Support\Facades\DB;

class LossController
{
    public function __construct(private FarmHierarchy $hierarchy, private HarvestStock $stock) {}

    public function index(Farm $farm, int $field, int $cycle, int $harvest)
    {
        $parent = $farm->fields()->findOrFail($field);
        $crop = $parent->cycles()->findOrFail($cycle);
        $batch = Harvest::where('crop_cycle_id', $cycle)->findOrFail($harvest);
        $rows = $batch->losses()->orderByDesc('loss_date')->orderByDesc('id')->paginate(25);
        return response()->json([
            'data' => $rows->items(), 'meta' => ['current_page' => $rows->currentPage(), 'last_page' => $rows->lastPage()],
            'editable' => ! $farm->archived_at && ! $parent->archived_at && HarvestStock::editable($crop),
            'balance' => $this->stock->batch($batch),
        ]);
    }

    public function save(LossRequest $request, Farm $farm, int $field, int $cycle, int $harvest, ?int $loss = null)
    {
        $reverse = $request->routeIs('mobile.losses.reverse');
        $values = $reverse ? [] : $request->values();
        return $this->hierarchy->write($request->user(), $farm, $field, function ($locked, $parent) use ($cycle, $harvest, $loss, $values, $reverse, $request) {
            $crop = $parent->cycles()->lockForUpdate()->findOrFail($cycle);
            $batch = Harvest::where('crop_cycle_id', $cycle)->lockForUpdate()->findOrFail($harvest);
            $hash = hash('sha256', json_encode($values, JSON_THROW_ON_ERROR));
            if ($loss === null) {
                $existing = $batch->losses()->where('submission_key', $request->validated('submission_key'))->first();
                if ($existing) {
                    return hash_equals($existing->submission_hash, $hash) ? response()->json(['data' => $existing, 'balance' => $this->stock->batch($batch)])
                        : response()->json(['code' => 'submission_changed'], 409);
                }
            }
            if (! HarvestStock::editable($crop)) {
                return response()->json(['code' => 'archived_read_only'], 409);
            }
            $row = $loss === null ? new HarvestLoss : $batch->losses()->lockForUpdate()->findOrFail($loss);
            if ($row->exists && ($row->version !== (int) $request->validated('version') || $row->reversed_at !== null)) {
                return response()->json(['code' => 'stale_version'], 409);
            }
            $balance = $this->stock->batch($batch);
            $capacity = BigDecimal::of($balance['remaining_kg'])->plus($row->quantity_kg ?? '0');
            if (! $reverse && $capacity->isLessThan($values['quantity_kg'])) {
                return response()->json(['code' => 'insufficient_stock', 'balance' => $balance], 409);
            }
            if ($row->exists) {
                $before = $row->only(['quantity_kg', 'quantity', 'unit', 'loss_date', 'details', 'reversed_at']);
                $row->forceFill($reverse ? ['reversed_at' => now()] : $values);
                $row->version++;
                DB::table('record_corrections')->insert([
                    'actor_id' => $request->user()->id, 'record_type' => 'harvest_loss', 'record_id' => $row->id,
                    'before_values' => json_encode($before, JSON_THROW_ON_ERROR),
                    'after_values' => json_encode($row->only(array_keys($before)), JSON_THROW_ON_ERROR), 'created_at' => now(),
                ]);
            } else {
                $row->forceFill($values + ['harvest_id' => $batch->id, 'submission_hash' => $hash, 'submission_key' => $request->validated('submission_key')]);
            }
            $row->save();
            return response()->json(['data' => $row->refresh(), 'balance' => $this->stock->batch($batch)], $loss === null ? 201 : 200);
        });
    }
}
