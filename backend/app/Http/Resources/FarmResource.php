<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FarmResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id, 'name' => $this->name, 'location' => $this->location,
            'archived' => $this->archived_at !== null, 'fields_count' => (int) $this->fields_count,
            'fields' => FieldResource::collection($this->whenLoaded('fields')),
        ];
    }
}
