<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FieldResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id, 'farm_id' => $this->farm_id, 'name' => $this->name,
            'location' => $this->location, 'area' => (string) $this->area, 'area_unit' => $this->area_unit,
            'soil_notes' => $this->soil_notes, 'water_notes' => $this->water_notes,
            'archived' => $this->archived_at !== null || $this->farm->archived_at !== null,
            'cycles_count' => (int) $this->cycles_count,
            'cycles' => $this->whenLoaded('cycles', fn () => $this->cycles->map->only(['id', 'status'])),
        ];
    }
}
