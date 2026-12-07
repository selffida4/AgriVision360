<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ActivityResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $day = now('UTC')->addMinutes((int) $request->input('offset_minutes', 0))->toDateString();

        return [...$this->resource->only(['id', 'crop_cycle_id', 'type', 'description', 'planned_date', 'completion_date', 'status', 'version']),
            'field_id' => $this->cycle->field_id, 'farm_id' => $this->cycle->field->farm_id,
            'read_only' => in_array($this->cycle->status, ['completed', 'archived'], true) || $this->cycle->field->archived_at !== null,
            'overdue' => in_array($this->status, ['scheduled', 'postponed'], true) && $this->planned_date < $day];
    }
}
