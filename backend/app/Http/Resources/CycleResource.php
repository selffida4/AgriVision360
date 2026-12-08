<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CycleResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            ...$this->resource->only(['id', 'field_id', 'crop', 'variety', 'season', 'sowing_date',
                'expected_harvest_date', 'expected_quantity', 'quantity_unit', 'expected_kg', 'budget_pkr', 'status']),
            'harvesting_complete' => (bool) $this->harvesting_complete,
            'parent_archived' => (bool) $this->parent_archived,
            'farm_name' => $this->whenHas('farm_name'),
            'actual_budget' => $this->whenHas('actual_budget'),
            'recorded_harvest_kg' => $this->whenHas('recorded_harvest_kg'),
            'field_name' => $this->whenHas('field_name'),
            'allowed_actions' => $this->when(isset($this->farm_name), fn () => $this->parent_archived ? [] : match ($this->status) {
                'planned' => ['edit', 'start'],
                'growing' => ['edit', 'harvest-complete'],
                'harvested' => ['edit'],
                'completed' => ['archive'],
                default => [],
            }),
        ];
    }
}
