<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\ActivityRequest;
use App\Http\Resources\ActivityResource;
use App\Models\Activity;
use App\Models\Farm;
use App\Services\FarmHierarchy;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class ActivityController
{
    public function __construct(private FarmHierarchy $hierarchy) {}

    private function owned(Request $request)
    {
        return Activity::query()->with('cycle.field')->whereHas('cycle.field.farm', fn ($q) => $q->where('user_id', $request->user()->id));
    }

    public function index(Request $request)
    {
        $args = $request->validate(['offset_minutes' => ['required', 'integer', 'between:-840,840'], 'date' => ['nullable', 'date_format:Y-m-d'],
            'status' => ['nullable', Rule::in(['scheduled', 'postponed', 'completed', 'cancelled', 'overdue'])], 'cycle' => ['nullable', 'integer', 'min:1']]);
        $q = $this->owned($request);
        if (isset($args['cycle'])) {
            $q->where('crop_cycle_id', $args['cycle']);
        }
        if (isset($args['date'])) {
            $q->where('planned_date', $args['date']);
        }
        if (($args['status'] ?? null) === 'overdue') {
            $q->whereIn('status', ['scheduled', 'postponed'])->where('planned_date', '<', now('UTC')->addMinutes((int) $args['offset_minutes'])->toDateString());
        } elseif (isset($args['status'])) {
            $q->where('status', $args['status']);
        }

        return ActivityResource::collection($q->orderBy('planned_date')->orderBy('id')->paginate(30));
    }

    public function show(Request $request, int $activity)
    {
        $request->validate(['offset_minutes' => ['required', 'integer', 'between:-840,840']]);

        return new ActivityResource($this->owned($request)->findOrFail($activity));
    }

    public function reminders(Request $request)
    {
        $request->validate(['offset_minutes' => ['required', 'integer', 'between:-840,840']]);

        return ActivityResource::collection($this->owned($request)->whereIn('status', ['scheduled', 'postponed'])
            ->whereHas('cycle', fn ($query) => $query->whereNotIn('status', ['completed', 'archived']))
            ->where('planned_date', '>=', now('UTC')->addMinutes((int) $request->offset_minutes)->toDateString())->orderBy('id')->get());
    }

    public function store(ActivityRequest $request, Farm $farm, int $field, int $cycle)
    {
        return $this->hierarchy->write($request->user(), $farm, $field, function ($locked, $parent) use ($request, $cycle) {
            $crop = $parent->cycles()->lockForUpdate()->findOrFail($cycle);
            if (in_array($crop->status, ['archived', 'completed'], true)) {
                return response()->json(['code' => 'archived_read_only'], 409);
            }
            $row = new Activity;
            $row->crop_cycle_id = $crop->id;
            $row->forceFill($request->safe()->only(['type', 'description', 'planned_date']))->save();

            return (new ActivityResource($row->refresh()->load('cycle.field')))->response()->setStatusCode(201);
        });
    }

    public function change(ActivityRequest $request, int $activity)
    {
        $owned = $this->owned($request)->findOrFail($activity);

        return $this->hierarchy->write($request->user(), $owned->cycle->field->farm, $owned->cycle->field_id, function ($locked, $parent) use ($owned, $request) {
            $crop = $parent->cycles()->lockForUpdate()->findOrFail($owned->crop_cycle_id);
            $row = Activity::where('crop_cycle_id', $crop->id)->lockForUpdate()->findOrFail($owned->id);
            if (in_array($crop->status, ['archived', 'completed'], true)) {
                return response()->json(['code' => 'archived_read_only'], 409);
            }
            if ($row->version !== (int) $request->version || ! in_array($row->status, ['scheduled', 'postponed'], true)) {
                return response()->json(['code' => 'stale_activity'], 409);
            }
            if ($request->routeIs('mobile.activities.update')) {
                $row->forceFill($request->safe()->only(['type', 'planned_date']));
                $row->description = $request->input('description');
            } elseif ($request->routeIs('mobile.activities.postpone')) {
                if ($request->planned_date <= $row->planned_date) {
                    throw ValidationException::withMessages(['planned_date' => ['Select a later date.']]);
                }
                $row->planned_date = $request->planned_date;
                $row->status = 'postponed';
            } elseif ($request->routeIs('mobile.activities.complete')) {
                $row->status = 'completed';
                $row->completion_date = now('UTC')->addMinutes((int) $request->offset_minutes)->toDateString();
            } else {
                $row->status = 'cancelled';
            }
            $row->version++;
            $row->save();

            return new ActivityResource($row->load('cycle.field'));
        });
    }
}
