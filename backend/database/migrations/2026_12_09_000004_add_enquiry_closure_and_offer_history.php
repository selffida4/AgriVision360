<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('market_enquiries', function (Blueprint $t) {
            $t->timestamp('responded_at')->nullable();
            $t->timestamp('closed_at')->nullable();
            $t->foreignId('closed_by')->nullable()->constrained('users')->restrictOnDelete();
        });
        DB::table('market_enquiries')->where('status', 'responded')->update(['responded_at' => DB::raw('updated_at')]);
        Schema::table('crop_offers', function (Blueprint $t) {
            $t->string('buyer_name')->nullable();
            $t->string('buyer_contact')->nullable();
            $t->uuid('submission_key')->nullable();
            $t->char('submission_hash', 64)->nullable();
            $t->unique(['listing_id', 'submission_key']);
        });
        Schema::create('crop_offer_history', function (Blueprint $t) {
            $t->id();
            $t->foreignId('offer_id')->constrained('crop_offers')->restrictOnDelete();
            $t->foreignId('actor_id')->nullable()->constrained('users')->restrictOnDelete();
            $t->string('status', 20);
            $t->string('reason', 32)->nullable();
            $t->timestamp('created_at');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('crop_offer_history');
        Schema::table('crop_offers', function (Blueprint $t) {
            $t->dropUnique(['listing_id', 'submission_key']);
            $t->dropColumn(['buyer_name', 'buyer_contact', 'submission_key', 'submission_hash']);
        });
        Schema::table('market_enquiries', function (Blueprint $t) {
            $t->dropConstrainedForeignId('closed_by');
            $t->dropColumn(['responded_at', 'closed_at']);
        });
    }
};
