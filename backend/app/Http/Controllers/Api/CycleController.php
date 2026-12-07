<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\CyclePlanRequest;
use App\Http\Resources\CycleResource;
use App\Models\Farm;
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

            return new CycleResource($record);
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

            return (new CycleResource($record->refresh()))->response()->setStatusCode($cycle === null ? 201 : 200);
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

            return new CycleResource($record);
        });
    }
}
