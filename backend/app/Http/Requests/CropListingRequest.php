<?php

namespace App\Http\Requests;

use App\Models\User;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class CropListingRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->role === User::FARMER;
    }

    public function rules(): array
    {
        return [
            'harvest_id' => ['required', 'integer', 'min:1'],
            'location' => ['required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'advertised_quantity' => ['required', 'string', 'max:32', 'regex:/^\d+(?:\.\d+)?$/D'],
            'quantity_unit' => ['required', Rule::in(['kg', 'maund'])],
            'price_pkr' => ['nullable', 'string', 'regex:/^\d{1,18}(?:\.\d{1,2})?$/D'],
            'billing_unit' => ['required_with:price_pkr', 'nullable', Rule::in(['per_kg', 'per_maund'])],
            'listing_category_id' => ['sometimes','integer','min:1'],
            'publish' => ['sometimes', 'boolean'],
        ];
    }
}
