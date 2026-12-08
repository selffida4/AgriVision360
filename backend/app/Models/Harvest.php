<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Harvest extends Model
{
    protected $casts = ['quantity_kg' => 'decimal:3', 'version' => 'integer'];
}
