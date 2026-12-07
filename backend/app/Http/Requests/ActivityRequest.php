<?php

namespace App\Http\Requests;

use App\Models\Activity;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class ActivityRequest extends FormRequest
{
    public function rules(): array
    {
        $rules = ['crop_cycle_id' => ['prohibited'], 'status' => ['prohibited'], 'completion_date' => ['prohibited'],
            'offset_minutes' => ['required', 'integer', 'between:-840,840']];
        if (! $this->routeIs('mobile.activities.store')) {
            $rules['version'] = ['required', 'integer', 'min:1'];
        }
        if ($this->routeIs('mobile.activities.store', 'mobile.activities.update')) {
            $rules += ['type' => ['required', Rule::in(Activity::TYPES)], 'description' => ['nullable', 'string', 'max:4000'], 'planned_date' => ['required', 'date_format:Y-m-d']];
        } elseif ($this->routeIs('mobile.activities.postpone')) {
            $rules['planned_date'] = ['required', 'date_format:Y-m-d'];
        }

        return $rules;
    }
}
