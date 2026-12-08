<?php

namespace App\Http\Requests;

use App\Models\Expense;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class ExpenseRequest extends FormRequest
{
    public function rules(): array
    {
        $money = ['string', 'regex:/^\d{1,18}(?:\.\d{1,2})?$/D'];
        if ($this->routeIs('mobile.expenses.confirm')) {
            return ['version' => ['required', 'integer', 'min:1'], 'amount_pkr' => ['sometimes', ...$money]];
        }

        return [
            'amount_pkr' => ['required', ...$money], 'expense_date' => ['required', 'date_format:Y-m-d'],
            'category' => ['required', Rule::in(array_keys(Expense::DEFAULTS))],
            'is_shared' => [$this->isMethod('post') ? 'sometimes' : 'prohibited', 'boolean'],
            'phase' => ['required_if:category,other', 'nullable', Rule::in(Expense::PHASES)],
            'status' => ['required', Rule::in(['actual', 'estimated'])],
            'description' => ['nullable', 'string', 'max:10000'],
            'activity_id' => ['nullable', 'integer', 'min:1'], 'harvest_id' => ['nullable', 'integer', 'min:1'],
            'submission_key' => [$this->isMethod('post') ? 'required' : 'prohibited', 'string', 'regex:/^[a-zA-Z0-9-]{16,64}$/D'],
            'version' => [$this->isMethod('put') ? 'required' : 'prohibited', 'integer', 'min:1'],
        ];
    }
}
