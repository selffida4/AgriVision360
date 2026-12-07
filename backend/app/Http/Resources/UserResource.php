<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'phone' => $this->phone,
            'email' => $this->email,
            'role' => $this->role,
            'district_or_service_area' => $this->district_or_service_area,
            'preferred_language' => $this->preferred_language,
            'contact_visibility' => $this->contact_visibility,
            'service_categories' => $this->serviceCategories->pluck('key')->values(),
            'must_change_password' => $this->must_change_password,
        ];
    }
}
