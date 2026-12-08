<?php

namespace App\Http\Resources;

use App\Services\HarvestStock;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class HarvestResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            ...$this->resource->only(['id', 'crop_cycle_id', 'harvest_date', 'quantity', 'unit', 'quantity_kg', 'grade', 'notes', 'version']),
            'balance' => app(HarvestStock::class)->balance($this->quantity_kg),
        ];
    }
}
