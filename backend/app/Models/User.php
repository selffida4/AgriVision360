<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, Notifiable;

    public const FARMER = 'farmer';
    public const PROVIDER = 'service_provider';
    public const ADMIN = 'admin';

    protected $fillable = [
        'name', 'phone', 'email', 'password', 'role', 'account_status',
        'district_or_service_area', 'preferred_language', 'contact_visibility', 'must_change_password',
    ];

    protected $hidden = ['password', 'remember_token'];

    protected function casts(): array
    {
        return ['must_change_password' => 'boolean'];
    }

    public function serviceCategories(): BelongsToMany
    {
        return $this->belongsToMany(ServiceCategory::class, 'service_category_user', 'user_id', 'category_key');
    }

    public function isActive(): bool
    {
        return $this->account_status === 'active';
    }

    public function isMobileUser(): bool
    {
        return in_array($this->role, [self::FARMER, self::PROVIDER], true);
    }
}
