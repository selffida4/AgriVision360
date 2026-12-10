<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('sales', function (Blueprint $t) {
            $t->id();
            $t->foreignId('farmer_id')->constrained('users')->restrictOnDelete();
            $t->foreignId('crop_cycle_id')->constrained()->restrictOnDelete();
            $t->foreignId('listing_id')->nullable()->constrained()->restrictOnDelete();
            $t->foreignId('offer_id')->nullable()->unique()->constrained('crop_offers')->restrictOnDelete();
            $t->date('sale_date');
            $t->string('buyer');
            $t->string('quantity', 32);
            $t->string('unit', 8);
            $t->decimal('quantity_kg', 20, 3);
            $t->decimal('price_pkr', 20, 2);
            $t->string('price_basis', 16);
            $t->decimal('gross_pkr', 50, 10);
            $t->boolean('costs_complete');
            $t->uuid('submission_key');
            $t->char('submission_hash', 64);
            $t->json('receipt')->nullable();
            $t->unsignedBigInteger('version')->default(1);
            $t->timestamps();
            $t->unique(['farmer_id', 'submission_key']);
            $t->index(['crop_cycle_id', 'sale_date', 'id']);
        });
        Schema::create('sale_harvest_allocations', function (Blueprint $t) {
            $t->foreignId('sale_id')->constrained()->restrictOnDelete();
            $t->foreignId('harvest_id')->constrained()->restrictOnDelete();
            $t->string('quantity', 32);
            $t->string('unit', 8);
            $t->decimal('quantity_kg', 20, 3);
            $t->primary(['sale_id', 'harvest_id']);
        });
        Schema::create('sale_expense_allocations', function (Blueprint $t) {
            $t->foreignId('sale_id')->constrained()->restrictOnDelete();
            $t->foreignId('expense_id')->constrained()->restrictOnDelete();
            $t->decimal('amount_pkr', 20, 2);
            $t->primary(['sale_id', 'expense_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sale_expense_allocations');
        Schema::dropIfExists('sale_harvest_allocations');
        Schema::dropIfExists('sales');
    }
};
