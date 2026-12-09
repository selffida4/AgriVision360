<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('listings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->restrictOnDelete();
            $table->foreignId('harvest_id')->nullable()->constrained()->restrictOnDelete();
            $table->string('category', 32);
            $table->string('title');
            $table->text('description')->nullable();
            $table->string('location');
            $table->string('availability')->nullable();
            $table->decimal('price_pkr', 20, 2)->nullable();
            $table->string('billing_unit', 16)->nullable();
            $table->string('advertised_quantity', 32)->nullable();
            $table->string('quantity_unit', 8)->nullable();
            $table->string('status', 20)->default('draft');
            $table->timestamp('price_updated_at')->nullable();
            $table->timestamp('first_activated_at')->nullable();
            $table->timestamp('expires_at')->nullable();
            $table->timestamps();
            $table->index(['status', 'category', 'expires_at']);
            $table->index(['user_id', 'id']);
        });
        Schema::create('listing_favourites', function (Blueprint $table) {
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('listing_id')->constrained()->cascadeOnDelete();
            $table->primary(['user_id', 'listing_id']);
        });
        Schema::create('crop_offers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('listing_id')->constrained('listings')->restrictOnDelete();
            $table->foreignId('provider_id')->nullable()->constrained('users')->restrictOnDelete();
            $table->string('source', 16);
            $table->string('status', 20);
            $table->string('ended_reason', 32)->nullable();
            $table->string('quantity', 32);
            $table->string('unit', 8);
            $table->decimal('quantity_kg', 20, 3);
            $table->decimal('price_pkr', 20, 2);
            $table->string('price_basis', 16);
            $table->json('estimated_costs')->nullable();
            $table->timestamp('expires_at');
            $table->timestamps();
            $table->index(['listing_id', 'status']);
        });
        Schema::create('market_reports', function (Blueprint $table) {
            $table->id();
            $table->foreignId('reporter_id')->constrained('users')->restrictOnDelete();
            $table->string('target_type', 16);
            $table->unsignedBigInteger('target_id');
            $table->string('reason', 48);
            $table->text('explanation')->nullable();
            $table->uuid('submission_key');
            $table->timestamp('created_at');
            $table->unique(['reporter_id', 'submission_key']);
            $table->index(['target_type', 'target_id']);
        });
        Schema::create('market_report_intakes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('report_id')->unique()->constrained('market_reports')->restrictOnDelete();
            $table->foreignId('actor_id')->constrained('users')->restrictOnDelete();
            $table->timestamp('received_at');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('market_report_intakes');
        Schema::dropIfExists('market_reports');
        Schema::dropIfExists('crop_offers');
        Schema::dropIfExists('listing_favourites');
        Schema::dropIfExists('listings');
    }
};
