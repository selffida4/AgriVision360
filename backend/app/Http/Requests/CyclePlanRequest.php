<?php

namespace App\Http\Requests;

use App\Services\CropPlanning;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class CyclePlanRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'crop' => ['required', 'string', 'max:255'], 'season' => ['required', 'string', 'max:255'],
            'sowing_date' => ['required', 'date_format:Y-m-d'], 'variety' => ['nullable', 'string', 'max:255'],
            'expected_harvest_date' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:sowing_date'],
            'expected_quantity' => ['required_with:quantity_unit', 'nullable', 'string', 'regex:/^\d{1,17}(?:\.\d{1,6})?$/D'],
            'quantity_unit' => ['required_with:expected_quantity', 'nullable', Rule::in(['kg', 'maund'])],
            'budget_pkr' => ['nullable', 'string', 'regex:/^\d{1,18}(?:\.\d{1,2})?$/D'],
            'field_id' => ['prohibited'], 'status' => ['prohibited'], 'harvesting_complete' => ['prohibited'],
        ];
    }

    public function plan(): array
    {
        $data = $this->validated();
        foreach (['variety', 'expected_harvest_date', 'expected_quantity', 'quantity_unit', 'budget_pkr'] as $key) {
            $data[$key] ??= null;
        }
        $data['expected_kg'] = $data['expected_quantity'] === null ? null :
            app(CropPlanning::class)->kilograms($data['expected_quantity'], $data['quantity_unit']);

        return $data;
    }
}
