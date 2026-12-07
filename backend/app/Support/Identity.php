<?php

namespace App\Support;

class Identity
{
    public static function phone(string $value): string
    {
        $value = preg_replace('/[\s()-]+/', '', trim($value));

        if (str_starts_with($value, '00')) {
            return '+'.substr($value, 2);
        }

        if (preg_match('/^03[0-9]{9}$/D', $value)) {
            return '+92'.substr($value, 1);
        }

        return $value;
    }

    public static function identifier(string $value): string
    {
        return str_contains($value, '@') ? strtolower(trim($value)) : self::phone($value);
    }
}
