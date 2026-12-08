<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('harvests', function (Blueprint $table) {
            $table->id();
            $table->foreignId('crop_cycle_id')->constrained()->restrictOnDelete();
            $table->date('harvest_date');
            $table->string('quantity', 32);
            $table->string('unit', 8);
            $table->decimal('quantity_kg', 20, 3);
            $table->string('grade')->nullable();
            $table->text('notes')->nullable();
            $table->unsignedBigInteger('version')->default(1);
            $table->string('submission_key', 64);
            $table->char('submission_hash', 64);
            $table->timestamps();
            $table->unique(['crop_cycle_id', 'submission_key']);
            $table->index(['crop_cycle_id', 'harvest_date', 'id']);
        });

        Schema::create('record_corrections', function (Blueprint $table) {
            $table->id();
            $table->foreignId('actor_id')->constrained('users')->restrictOnDelete();
            $table->string('record_type', 32);
            $table->unsignedBigInteger('record_id');
            $table->json('before_values');
            $table->json('after_values');
            $table->timestamp('created_at');
            $table->index(['record_type', 'record_id', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('record_corrections');
        Schema::dropIfExists('harvests');
    }
};
