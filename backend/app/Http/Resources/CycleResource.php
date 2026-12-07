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
        ];
    }
}
