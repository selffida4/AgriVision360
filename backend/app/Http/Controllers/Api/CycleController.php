<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\CyclePlanRequest;
use App\Http\Resources\CycleResource;
use App\Models\Farm;
use App\Models\Field;
use App\Models\CropCycle;
use App\Services\CropPlanning;
use App\Services\FarmHierarchy;
use Illuminate\Http\Request;

class CycleController
{
    public function __construct(private FarmHierarchy $hierarchy) {}

    public function index(Farm $farm, int $field)
    {
        $parent = $farm->fields()->findOrFail($field);

        return CycleResource::collection($parent->cycles()->orderByDesc('id')->paginate())
            ->additional(['crop_suggestions' => CropPlanning::SUGGESTIONS, 'parent_archived' => $farm->archived_at !== null || $parent->archived_at !== null]);
    }

    public function show(Farm $farm, int $field, int $cycle)
    {
        $parent = $farm->fields()->findOrFail($field);

        $record = $parent->cycles()->findOrFail($cycle);
        return $this->detail($record, $farm, $parent);
    }

    private function detail(CropCycle $record, Farm $farm, Field $parent): CycleResource
    {
        $record->farm_name = $farm->name;
        $record->actual_budget = app(\App\Services\CropBudget::class)->summary($record);
        $record->recorded_harvest_kg = app(\App\Services\HarvestStock::class)->cycle($record->id)['harvested_kg'];
        $record->field_name = $parent->name;
        $record->parent_archived = $farm->archived_at !== null || $parent->archived_at !== null;
        return new CycleResource($record);
    }

    public function progress(Request $request, Farm $farm, int $field, int $cycle)
    {
        $harvest = $request->routeIs('mobile.cycles.harvest');

        return $this->hierarchy->write($request->user(), $farm, $field, function ($locked, $parent) use ($cycle, $harvest) {
            $record = $parent->cycles()->lockForUpdate()->findOrFail($cycle);
            if ($record->status !== ($harvest ? 'growing' : 'planned')) {
                return response()->json(['code' => 'invalid_cycle_transition'], 409);
            }
            $record->status = $harvest ? 'harvested' : 'growing';
            $record->harvesting_complete = $harvest;
            $record->save();

            return $this->detail($record, $locked, $parent);
        });
    }

    public function save(CyclePlanRequest $request, Farm $farm, int $field, ?int $cycle = null)
    {
        $plan = $request->plan();

        return $this->hierarchy->write($request->user(), $farm, $field, function ($locked, $parent) use ($cycle, $plan) {
            $record = $cycle === null ? $parent->cycles()->make() : $parent->cycles()->lockForUpdate()->findOrFail($cycle);
            if (in_array($record->status, ['completed', 'archived'], true)) {
                return response()->json(['code' => 'archived_read_only'], 409);
            }
            $record->forceFill($plan)->save();

            return ($this->detail($record->refresh(), $locked, $parent))->response()->setStatusCode($cycle === null ? 201 : 200);
        });
    }

    public function archive(Request $request, Farm $farm, int $field, int $cycle)
    {
        return $this->hierarchy->write($request->user(), $farm, $field, function ($locked, $parent) use ($cycle) {
            $record = $parent->cycles()->lockForUpdate()->findOrFail($cycle);
            if ($record->status !== 'completed') {
                return response()->json(['code' => 'invalid_cycle_transition'], 409);
            }
            $record->status = 'archived';
            $record->save();

            return $this->detail($record, $locked, $parent);
        });
    }
}
