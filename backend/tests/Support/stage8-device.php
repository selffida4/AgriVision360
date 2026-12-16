<?php

// Ephemeral device/integration fixtures only. No production content or real users.
use App\Models\User;
use App\Models\Farm;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Contracts\Console\Kernel;

if (PHP_SAPI!=='cli' || getenv('DB_DATABASE')!=='agrivision360_evaluation' || getenv('DB_PORT')!=='33328') exit(2);
require __DIR__.'/../../vendor/autoload.php';
$app=require __DIR__.'/../../bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();
if (DB::getDatabaseName()!=='agrivision360_evaluation' || !app()->environment('evaluation')) exit(2);
$secret=trim(fgets(STDIN));
if (strlen($secret)<16) exit(3);
DB::transaction(function () use ($secret) {
    foreach (['farmer'=>'en','service_provider'=>'ur'] as $role=>$language) {
        $email="device-$role@example.test";
        if (User::whereEmail($email)->exists()) throw new RuntimeException('Device fixture already provisioned.');
        $u=User::create(['role'=>$role,'phone'=>'03'.random_int(100000000,999999999),'email'=>$email,
            'password'=>bcrypt($secret),'name'=>'Device QA','district_or_service_area'=>'QA','preferred_language'=>$language]);
        if ($role===User::PROVIDER) {
            $u->serviceCategories()->sync(['machinery_rental']);
            continue;
        }
        $farm=Farm::forceCreate(['user_id'=>$u->id,'name'=>'QA Farm','location'=>'QA']);
        $field=$farm->fields()->create(['name'=>'QA Field','location'=>'QA','area'=>'2','area_unit'=>'acre']);
        $cycle=$field->cycles()->create();
        $cycle->forceFill(['status'=>'growing','crop'=>'QA Wheat','sowing_date'=>today()->subMonths(3),
            'season'=>'Rabi','budget_pkr'=>'1200.40','expected_quantity'=>'120','quantity_unit'=>'kg','expected_kg'=>'120.000'])->save();
        $record=fn()=>['crop_cycle_id'=>$cycle->id,'submission_key'=>Str::uuid(),'submission_hash'=>hash('sha256',Str::random(32)),
            'created_at'=>now(),'updated_at'=>now()];
        DB::table('harvests')->insert($record()+['harvest_date'=>today(),'quantity'=>'80.001','unit'=>'kg','quantity_kg'=>'80.001']);
        DB::table('expenses')->insert($record()+['amount_pkr'=>'755.05','expense_date'=>today(),'category'=>'seeds','phase'=>'cultivation','status'=>'actual']);
        echo "Test cycle $cycle->id\n";
    }
});
