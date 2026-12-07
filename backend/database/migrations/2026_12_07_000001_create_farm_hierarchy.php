<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('farms', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->constrained()->restrictOnDelete();
            $table->string('name');
            $table->string('location');
            $table->timestamp('archived_at')->nullable();
            $table->timestamps();
        });
        Schema::create('fields', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('farm_id')->constrained()->restrictOnDelete();
            $table->string('name');
            $table->string('location');
            $table->decimal('area', 20, 6);
            $table->string('area_unit', 8);
            $table->text('soil_notes')->nullable();
            $table->text('water_notes')->nullable();
            $table->timestamp('archived_at')->nullable();
            $table->timestamps();
        });
        // The field history guard needs the cycle identity before its editor ships.
        Schema::create('crop_cycles', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('field_id')->constrained()->restrictOnDelete();
            $table->string('status', 16)->default('planned');
            $table->timestamps();
            $table->index(['field_id', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('crop_cycles');
        Schema::dropIfExists('fields');
        Schema::dropIfExists('farms');
    }
};
