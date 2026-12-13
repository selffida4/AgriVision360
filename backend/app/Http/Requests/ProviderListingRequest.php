<?php

namespace App\Http\Requests;

use App\Models\Listing;
use App\Models\User;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class ProviderListingRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->role === User::PROVIDER;
    }

    public function rules(): array
    {
        $category = $this->input('category');
        $units = is_string($category) ? Listing::BILLING[$category] ?? [] : [];

        return [
            'category' => ['required', Rule::in(array_keys(Listing::BILLING))],
            'billing_unit' => ['required', Rule::in($units)],
            'price_pkr' => ['required', 'string', 'regex:/^\d{1,18}(?:\.\d{1,2})?$/D'],
            'title' => ['required', 'string', 'max:255'],
            'location' => ['required', 'string', 'max:255'],
            'availability' => ['required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'listing_category_id' => ['sometimes','integer','min:1'],
            'publish' => ['sometimes', 'boolean'],
        ];
    }
}
