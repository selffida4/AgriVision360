<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class HarvestLoss extends Model
{
    protected $casts = ['quantity_kg' => 'decimal:3', 'version' => 'integer'];
    protected $hidden = ['submission_key', 'submission_hash', 'updated_at', 'created_at'];
}
