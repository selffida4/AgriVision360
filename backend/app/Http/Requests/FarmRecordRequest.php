<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class FarmRecordRequest extends FormRequest
{
    public function rules(): array
    {
        $rules = [
            'name' => ['required', 'string', 'max:255'],
            'location' => ['required', 'string', 'max:255'],
            'user_id' => ['prohibited'],
            'farm_id' => ['prohibited'],
            'archived_at' => ['prohibited'],
        ];
        if ($this->routeIs('mobile.fields.*')) {
            $rules += [
                'area' => ['bail', 'required', 'string', 'regex:/^\d{1,14}(?:\.\d{1,6})?$/D', 'not_regex:/^0+(?:\.0+)?$/D'],
                'area_unit' => ['required', Rule::in(['acre', 'kanal'])],
                'soil_notes' => ['nullable', 'string', 'max:65535'],
                'water_notes' => ['nullable', 'string', 'max:65535'],
            ];
        }

        return $rules;
    }
}
