<?php

namespace App\Http\Requests;

use App\Models\User;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class SaleRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->role === User::FARMER;
    }

    protected function prepareForValidation(): void
    {
        $this->merge(['submission_key' => $this->header('Idempotency-Key')]);
    }

    public function rules(): array
    {
        $quantity = ['required', 'string', 'max:32', 'regex:/^\d+(?:\.\d+)?$/D'];
        $unit = ['required', Rule::in(['kg', 'maund'])];
        $money = ['required', 'string', 'regex:/^\d{1,18}(?:\.\d{1,2})?$/D'];

        return ['submission_key' => ['required', 'uuid'], 'confirmed' => ['required', 'accepted'], 'buyer' => ['required', 'string', 'max:255'],
            'sale_date' => ['required', 'date_format:Y-m-d'], 'quantity' => $quantity, 'unit' => $unit, 'price_pkr' => $money, 'price_basis' => ['required', Rule::in(['per_kg', 'per_maund'])],
            'listing_id' => ['nullable', 'integer', 'min:1'], 'offer_id' => ['nullable', 'integer', 'min:1'], 'costs_complete' => ['required', 'boolean'],
            'batches' => ['required', 'array', 'list', 'min:1'], 'batches.*' => ['array:harvest_id,quantity,unit'], 'batches.*.harvest_id' => ['required', 'integer', 'distinct', 'min:1'],
            'batches.*.quantity' => $quantity, 'batches.*.unit' => $unit, 'costs' => ['present', 'array', 'list'], 'costs.*' => ['array:expense_id,amount_pkr'],
            'costs.*.expense_id' => ['required', 'integer', 'min:1', 'distinct'], 'costs.*.amount_pkr' => $money];
    }
}
