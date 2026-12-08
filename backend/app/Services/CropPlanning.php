<?php

namespace App\Services;

use Brick\Math\BigDecimal;
use Brick\Math\Exception\RoundingNecessaryException;
use Illuminate\Validation\ValidationException;

class CropPlanning
{
    public const SUGGESTIONS = ['wheat', 'rice', 'cotton', 'maize', 'sugarcane', 'potato', 'onion', 'tomato', 'mango', 'citrus', 'fodder', 'pulses'];

    public function kilograms(string $quantity, string $unit, string $field = 'expected_quantity'): string
    {
        $value = BigDecimal::of($quantity)->multipliedBy($unit === 'maund' ? 40 : 1);
        try {
            $kg = $value->toScale(3);
        } catch (RoundingNecessaryException) {
            throw ValidationException::withMessages([$field => ['Quantity must be representable to 0.001 kg.']]);
        }
        if ($kg->isLessThanOrEqualTo(0) || $kg->isGreaterThan('99999999999999999.999')) {
            throw ValidationException::withMessages([$field => ['Invalid quantity.']]);
        }

        return (string) $kg;
    }
}
