<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('listing_categories',function (Blueprint $t) {
            $t->id(); $t->string('family',32); $t->string('legacy_key',32)->nullable()->unique();
            $t->string('name_en',100)->unique(); $t->string('name_ur',100)->unique();
            $t->boolean('active')->default(true); $t->unsignedBigInteger('revision')->default(0);
        });
        Schema::table('listings',function (Blueprint $t) {
            $t->foreignId('listing_category_id')->nullable()->constrained('listing_categories')->restrictOnDelete();
        });
        foreach ([
            ['crop','crop','Crop','فصل'],['machinery_sales','machinery_sales','Machinery sale','مشینری کی فروخت'],
            ['machinery_rental','machinery_rental','Machinery rental','کرائے پر مشینری'],
            ['labour','services','Labour','مزدوری'],['agricultural_services','services','Agricultural services','زرعی خدمات'],
        ] as [$key,$family,$en,$ur]) {
            $id=DB::table('listing_categories')->insertGetId(['family'=>$family,'legacy_key'=>$key,'name_en'=>$en,'name_ur'=>$ur]);
            DB::table('listings')->where('category',$key)->update(['listing_category_id'=>$id]);
        }
    }

    public function down(): void
    {
        Schema::table('listings',fn (Blueprint $t) => $t->dropConstrainedForeignId('listing_category_id'));
        Schema::dropIfExists('listing_categories');
    }
};
