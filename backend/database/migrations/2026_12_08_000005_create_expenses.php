<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('expenses', function (Blueprint $table) {
            $table->id();
            $table->foreignId('crop_cycle_id')->constrained()->restrictOnDelete();
            $table->decimal('amount_pkr', 20, 2);
            $table->date('expense_date');
            $table->string('category', 40);
            $table->string('phase', 32);
            $table->text('description')->nullable();
            $table->string('status', 12);
            $table->foreignId('activity_id')->nullable()->constrained()->restrictOnDelete();
            $table->foreignId('harvest_id')->nullable()->constrained()->restrictOnDelete();
            $table->unsignedBigInteger('version')->default(1);
            $table->string('submission_key', 64);
            $table->char('submission_hash', 64);
            $table->timestamps();
            $table->unique(['crop_cycle_id', 'submission_key']);
            $table->index(['crop_cycle_id', 'expense_date', 'id']);
            $table->index(['crop_cycle_id', 'status', 'phase']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('expenses');
    }
};
