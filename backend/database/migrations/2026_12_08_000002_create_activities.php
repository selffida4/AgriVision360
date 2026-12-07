<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('activities', function (Blueprint $table) {
            $table->id();
            $table->foreignId('crop_cycle_id')->constrained()->restrictOnDelete();
            $table->string('type', 32);
            $table->text('description')->nullable();
            $table->date('planned_date');
            $table->date('completion_date')->nullable();
            $table->string('status', 16)->default('scheduled');
            $table->unsignedInteger('version')->default(1);
            $table->timestamps();
            $table->index(['crop_cycle_id', 'planned_date', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('activities');
    }
};
