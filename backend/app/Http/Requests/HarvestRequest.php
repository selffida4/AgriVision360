<?php

namespace App\Http\Requests;

use App\Services\CropPlanning;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class HarvestRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'quantity' => ['bail', 'required', 'string', 'max:32', 'regex:/^\d+(?:\.\d+)?$/D'],
            'unit' => ['required', Rule::in(['kg', 'maund'])],
            'harvest_date' => ['required', 'date_format:Y-m-d'],
            'grade' => ['nullable', 'string', 'max:255'],
            'notes' => ['nullable', 'string', 'max:10000'],
            'submission_key' => [$this->isMethod('post') ? 'required' : 'prohibited', 'string', 'regex:/^[a-zA-Z0-9-]{16,64}$/D'],
            'version' => [$this->isMethod('put') ? 'required' : 'prohibited', 'integer', 'min:1'],
        ];
    }

    public function values(): array
    {
        $input = $this->validated();
        return [
            'harvest_date' => $input['harvest_date'],
            'quantity' => $input['quantity'],
            'unit' => $input['unit'],
            'quantity_kg' => app(CropPlanning::class)->kilograms($input['quantity'], $input['unit'], 'quantity'),
            'grade' => $input['grade'] ?? null,
            'notes' => $input['notes'] ?? null,
        ];
    }
}
