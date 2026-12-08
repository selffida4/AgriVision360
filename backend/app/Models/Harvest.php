<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Harvest extends Model
{
    protected $casts = ['quantity_kg' => 'decimal:3', 'version' => 'integer'];

    public function losses(): \Illuminate\Database\Eloquent\Relations\HasMany
    {
        return $this->hasMany(HarvestLoss::class);
    }
}
