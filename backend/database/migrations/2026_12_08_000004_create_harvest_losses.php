<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('harvest_losses', function (Blueprint $table) {
            $table->id();
            $table->foreignId('harvest_id')->constrained()->restrictOnDelete();
            $table->date('loss_date');
            $table->text('details')->nullable();
            $table->string('quantity', 32);
            $table->string('unit', 8);
            $table->decimal('quantity_kg', 20, 3);
            $table->timestamp('reversed_at')->nullable();
            $table->unsignedBigInteger('version')->default(1);
            $table->string('submission_key', 64);
            $table->char('submission_hash', 64);
            $table->timestamps();
            $table->unique(['harvest_id', 'submission_key']);
            $table->index(['harvest_id', 'reversed_at', 'id']);
        });
    }
    public function down(): void { Schema::dropIfExists('harvest_losses'); }
};
