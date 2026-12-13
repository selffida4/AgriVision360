<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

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
            ->whereNull('moderation_state')
            ->whereIn('status', ['active', 'partially_available'])
            ->where('expires_at', '>', now())
            ->where(fn ($q) => $q->where('category', '!=', 'crop')->orWhereIn('harvest_id',
                DB::table('harvests as h')->join('crop_cycles as c', 'c.id', '=', 'h.crop_cycle_id')
                    ->join('fields as f', 'f.id', '=', 'c.field_id')->join('farms as farm', 'farm.id', '=', 'f.farm_id')
                    ->whereNull('f.archived_at')->whereNull('farm.archived_at')->whereNotIn('c.status', ['completed', 'archived'])->select('h.id')))
            ->whereIn('user_id', User::query()->where('account_status', 'active')->select('id'));
    }
}
