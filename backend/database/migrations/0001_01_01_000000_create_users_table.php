<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('users', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 120);
            $table->string('phone', 16)->unique();
            $table->string('email', 254)->nullable()->unique();
            $table->string('password');
            $table->string('role', 24);
            $table->string('account_status', 24)->default('active');
            $table->string('district_or_service_area', 120)->nullable();
            $table->string('preferred_language', 2)->default('en');
            $table->string('contact_visibility', 20)->default('hidden');
            $table->boolean('must_change_password')->default(false);
            $table->rememberToken();
            $table->timestamps();
        });

        Schema::create('service_categories', function (Blueprint $table): void {
            $table->string('key', 40)->primary();
            $table->boolean('is_active')->default(true);
        });

        Schema::create('service_category_user', function (Blueprint $table): void {
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('category_key', 40);
            $table->foreign('category_key')->references('key')->on('service_categories');
            $table->primary(['user_id', 'category_key']);
        });

        Schema::create('password_reset_tokens', function (Blueprint $table): void {
            $table->foreignId('user_id')->primary()->constrained()->cascadeOnDelete();
            $table->string('token_hash', 64)->unique();
            $table->timestamp('created_at');
        });

        Schema::create('admin_activity_logs', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('actor_id')->constrained('users');
            $table->foreignId('target_id')->constrained('users');
            $table->string('action', 60);
            $table->string('reason', 255);
            $table->timestamp('created_at');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('admin_activity_logs');
        Schema::dropIfExists('password_reset_tokens');
        Schema::dropIfExists('service_category_user');
        Schema::dropIfExists('service_categories');
        Schema::dropIfExists('users');
    }
};
