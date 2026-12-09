<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('listing_images', function (Blueprint $table) {
            $table->id();
            $table->foreignId('listing_id')->constrained()->restrictOnDelete();
            $table->string('path')->unique();
            $table->string('mime', 32);
            $table->uuid('upload_key');
            $table->char('digest', 64);
            $table->unique(['listing_id', 'upload_key']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('listing_images');
    }
};
