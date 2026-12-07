<?php

namespace App\Http\Requests;

use App\Models\User;
use App\Support\Identity;
use Closure;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class AccountRequest extends FormRequest
{
    protected function prepareForValidation(): void
    {
        if (is_string($this->input('phone'))) {
            $this->merge(['phone' => Identity::phone($this->string('phone')->toString())]);
        }
        if (is_string($this->input('email'))) {
            $this->merge(['email' => strtolower(trim($this->string('email')->toString()))]);
        }
    }

    public function rules(): array
    {
        $registration = $this->routeIs('mobile.register');
        $role = $registration ? $this->input('role') : $this->user()->role;
        $provider = $role === User::PROVIDER;
        $phone = Rule::unique('users', 'phone');
        $email = Rule::unique('users', 'email');
        if (! $registration) {
            $phone->ignore($this->user()->id);
            $email->ignore($this->user()->id);
        }

        return [
            'name' => ['required', 'string', 'max:120'],
            'phone' => ['required', 'string', 'regex:/^\+[1-9][0-9]{7,14}$/D', $phone],
            'email' => ['nullable', 'email', 'max:254', $email],
            'role' => $registration ? ['required', Rule::in([User::FARMER, User::PROVIDER])] : ['prohibited'],
            'password' => $registration ? self::passwordRules() : ['prohibited'],
            'district_or_service_area' => ['required', 'string', 'max:120'],
            'preferred_language' => ['required', Rule::in(['en', 'ur'])],
            'contact_visibility' => $registration ? ['prohibited'] : ['required', Rule::in(['hidden', 'deal_contacts', 'all_signed_in'])],
            'service_categories' => $provider ? ['required', 'array', 'min:1'] : ['prohibited'],
            'service_categories.*' => ['string', 'distinct', Rule::exists('service_categories', 'key')->where('is_active', true)],
        ];
    }

    public static function passwordRules(): array
    {
        return [
            'required', 'string', 'min:8', 'max:72', 'confirmed',
            function (string $field, mixed $value, Closure $fail): void {
                if (is_string($value) && strlen($value) > 72) {
                    $fail('The password exceeds the supported length.');
                }
            },
        ];
    }
}
