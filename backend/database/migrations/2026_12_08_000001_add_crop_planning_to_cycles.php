<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('crop_cycles', function (Blueprint $table) {
            $table->string('crop')->nullable();
            $table->string('variety')->nullable();
            $table->string('season')->nullable();
            $table->date('sowing_date')->nullable();
            $table->date('expected_harvest_date')->nullable();
            $table->string('expected_quantity', 28)->nullable();
            $table->string('quantity_unit', 8)->nullable();
            $table->decimal('expected_kg', 20, 3)->nullable();
            $table->decimal('budget_pkr', 20, 2)->nullable();
            $table->boolean('harvesting_complete')->default(false);
        });
    }

    public function down(): void
    {
        Schema::table('crop_cycles', fn (Blueprint $table) => $table->dropColumn([
            'crop', 'variety', 'season', 'sowing_date', 'expected_harvest_date',
            'expected_quantity', 'quantity_unit', 'expected_kg', 'budget_pkr', 'harvesting_complete',
        ]));
    }
};
