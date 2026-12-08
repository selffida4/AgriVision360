<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('expenses', fn (Blueprint $table) => $table->boolean('is_shared')->default(false));
        Schema::create('expense_crop_shares', function (Blueprint $table) {
            $table->id();
            $table->foreignId('expense_id')->constrained()->restrictOnDelete();
            $table->foreignId('crop_cycle_id')->constrained()->restrictOnDelete();
            $table->decimal('amount_pkr', 20, 2);
            $table->unique(['expense_id', 'crop_cycle_id']);
            $table->index(['crop_cycle_id', 'expense_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('expense_crop_shares');
        Schema::table('expenses', fn (Blueprint $table) => $table->dropColumn('is_shared'));
    }
};
