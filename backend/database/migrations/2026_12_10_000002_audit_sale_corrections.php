<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('sales', function (Blueprint $t) {
            $t->foreignId('costs_confirmed_by')->nullable()->constrained('users')->restrictOnDelete();
            $t->timestamp('costs_confirmed_at')->nullable();
            $t->text('missing_costs')->nullable();
            $t->json('identified_expenses')->nullable();
        });
        // Existing true flags came from the owning Farmer's explicit create-time declaration.
        DB::table('sales')->where('costs_complete', true)->update(['costs_confirmed_by' => DB::raw('farmer_id'), 'costs_confirmed_at' => DB::raw('created_at')]);
        Schema::create('sale_audits', function (Blueprint $t) {
            $t->id();
            $t->foreignId('sale_id')->constrained()->restrictOnDelete();
            $t->foreignId('actor_id')->constrained('users')->restrictOnDelete();
            $t->string('action', 32);
            $t->text('reason');
            $t->json('before_values');
            $t->json('after_values');
            $t->timestamp('created_at');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sale_audits');
        Schema::table('sales', function (Blueprint $t) {
            $t->dropConstrainedForeignId('costs_confirmed_by');
            $t->dropColumn(['costs_confirmed_at', 'missing_costs', 'identified_expenses']);
        });
    }
};
