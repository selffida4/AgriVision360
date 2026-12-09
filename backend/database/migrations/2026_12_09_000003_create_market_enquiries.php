<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('market_enquiries', function (Blueprint $table) {
            $table->id();
            $table->foreignId('listing_id')->constrained()->restrictOnDelete();
            $table->foreignId('sender_id')->constrained('users')->restrictOnDelete();
            $table->text('message')->nullable();
            $table->string('quantity', 32)->nullable();
            $table->string('unit', 8)->nullable();
            $table->decimal('price_pkr', 20, 2)->nullable();
            $table->string('price_basis', 16)->nullable();
            $table->string('status', 16)->default('new');
            $table->text('response')->nullable();
            $table->uuid('submission_key');
            $table->char('submission_hash', 64);
            $table->timestamps();
            $table->unique(['sender_id', 'submission_key']);
            $table->index(['listing_id', 'id']);
        });
        Schema::create('market_notifications', function (Blueprint $table) {
            $table->id();
            $table->foreignId('recipient_id')->constrained('users')->restrictOnDelete();
            $table->string('event', 48);
            $table->string('target_type', 16);
            $table->unsignedBigInteger('target_id');
            $table->timestamp('created_at');
            $table->timestamp('read_at')->nullable();
            $table->unique(['recipient_id', 'event', 'target_type', 'target_id'], 'market_notification_once');
            $table->index(['recipient_id', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('market_notifications');
        Schema::dropIfExists('market_enquiries');
    }
};
