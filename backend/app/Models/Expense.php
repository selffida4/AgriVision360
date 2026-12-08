<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Expense extends Model
{
    public const PHASES = ['cultivation', 'harvest_post_harvest', 'selling'];

    public const DEFAULTS = [
        'seeds' => 'cultivation', 'fertilizer' => 'cultivation', 'crop_protection' => 'cultivation', 'labour' => 'cultivation',
        'machinery' => 'cultivation', 'irrigation' => 'cultivation', 'fuel_electricity' => 'cultivation', 'cultivation_activities' => 'cultivation',
        'harvesting' => 'harvest_post_harvest', 'storage' => 'harvest_post_harvest', 'packaging' => 'selling', 'transport' => 'selling',
        'loading_unloading' => 'selling', 'commission' => 'selling', 'other' => null,
    ];

    protected $casts = ['amount_pkr' => 'decimal:2', 'crop_amount_pkr' => 'decimal:2', 'version' => 'integer', 'is_shared' => 'boolean'];

    protected $hidden = ['submission_key', 'submission_hash', 'created_at', 'updated_at'];
}
