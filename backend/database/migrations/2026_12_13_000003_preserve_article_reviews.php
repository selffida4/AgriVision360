<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('knowledge_reviews',function (Blueprint $t) {
            $t->id();
            $t->foreignId('version_id')->constrained('knowledge_versions')->restrictOnDelete();
            $t->foreignId('reviewer_id')->constrained('users')->restrictOnDelete();
            $t->unsignedBigInteger('revision');
            $t->char('content_hash',64);
            $t->json('content');
            $t->date('review_date');
            $t->timestamp('created_at');
            $t->unique(['version_id','revision']);
        });
    }
    public function down(): void { Schema::dropIfExists('knowledge_reviews'); }
};
