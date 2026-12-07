<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Field extends Model
{
    protected $fillable = ['name', 'location', 'area', 'area_unit', 'soil_notes', 'water_notes'];

    public function farm(): BelongsTo
    {
        return $this->belongsTo(Farm::class);
    }

    public function cycles(): HasMany
    {
        return $this->hasMany(CropCycle::class);
    }
}
