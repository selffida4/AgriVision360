<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('crop_decisions', function (Blueprint $t) {
            $t->id();
            $t->foreignId('crop_cycle_id')->constrained()->restrictOnDelete();
            $t->foreignId('actor_id')->constrained('users')->restrictOnDelete();
            $t->string('action', 32);
            $t->text('reason')->nullable();
            $t->json('context');
            $t->timestamp('created_at');
            $t->index(['crop_cycle_id', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('crop_decisions');
    }
};
