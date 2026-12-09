<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;

class Listing extends Model
{
    public const BILLING = [
        'machinery_sales' => ['per_item'],
        'machinery_rental' => ['per_hour', 'per_day', 'per_acre'],
        'labour' => ['per_hour', 'per_day', 'per_acre', 'per_job'],
        'agricultural_services' => ['per_hour', 'per_day', 'per_acre', 'per_job'],
    ];

    protected $fillable = ['category', 'title', 'description', 'location', 'availability', 'price_pkr', 'billing_unit'];

    protected $casts = ['price_pkr' => 'decimal:2', 'first_activated_at' => 'immutable_datetime', 'expires_at' => 'immutable_datetime', 'price_updated_at' => 'immutable_datetime'];

    public function scopeDiscoverable(Builder $query, User $viewer): Builder
    {
        return $query->whereIn('category', $viewer->role === User::PROVIDER ? [...array_keys(self::BILLING), 'crop'] : array_keys(self::BILLING))
            ->whereIn('status', ['active', 'partially_available'])
            ->where('expires_at', '>', now())
            ->whereIn('user_id', User::query()->where('account_status', 'active')->select('id'));
    }
}
