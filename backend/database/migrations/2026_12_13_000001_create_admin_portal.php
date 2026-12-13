<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('users', function (Blueprint $t) {
            $t->unsignedBigInteger('admin_revision')->default(0);
        });
        Schema::table('listings', function (Blueprint $t) {
            $t->string('moderation_state', 12)->nullable()->index();
            $t->unsignedBigInteger('moderation_revision')->default(0);
        });
        Schema::table('market_reports', function (Blueprint $t) {
            $t->timestamp('resolved_at')->nullable()->index();
            $t->string('decision', 32)->nullable();
        });
        Schema::create('portal_events', function (Blueprint $t) {
            $t->id();
            $t->foreignId('actor_id')->constrained('users');
            $t->string('action', 48);
            $t->string('target_type', 24);
            $t->unsignedBigInteger('target_id');
            $t->foreignId('report_id')->nullable()->constrained('market_reports');
            $t->text('reason')->nullable();
            $t->string('previous_state', 40)->nullable();
            $t->string('result_state', 40)->nullable();
            $t->timestamp('created_at');
            $t->index(['target_type', 'target_id']);
        });
        Schema::create('knowledge_versions', function (Blueprint $t) {
            $t->id();
            $t->uuid('article_group');
            $t->string('language', 2);
            $t->string('title');
            $t->string('crop')->nullable();
            $t->string('topic')->nullable();
            $t->text('body')->nullable();
            $t->string('source', 1000)->nullable();
            $t->date('review_date')->nullable();
            $t->foreignId('reviewer_id')->nullable()->constrained('users');
            $t->timestamp('reviewed_at')->nullable();
            $t->string('review_hash', 64)->nullable();
            $t->string('status', 20)->default('draft');
            $t->unsignedBigInteger('revision')->default(0);
            $t->timestamps();
            $t->unique(['article_group', 'language']);
            $t->index(['status', 'language']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('knowledge_versions');
        Schema::dropIfExists('portal_events');
        Schema::table('market_reports', fn (Blueprint $t) => $t->dropColumn(['resolved_at','decision']));
        Schema::table('listings', fn (Blueprint $t) => $t->dropColumn(['moderation_state','moderation_revision']));
        Schema::table('users', fn (Blueprint $t) => $t->dropColumn('admin_revision'));
    }
};
