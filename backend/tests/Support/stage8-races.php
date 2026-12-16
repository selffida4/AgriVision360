<?php

use App\Models\User;
use App\Models\Farm;
use App\Services\HarvestStock;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Symfony\Component\Process\Process;

// CLI only. Run after migrations on the disposable test database.
if (PHP_SAPI!=='cli' || getenv('DB_DATABASE')!=='agrivision360_stage8_test' || getenv('DB_PORT')!=='33328') exit(2);
require __DIR__.'/../../vendor/autoload.php';
$app=require __DIR__.'/../../bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();
if (DB::getDatabaseName()!=='agrivision360_stage8_test' || DB::getDriverName()!=='mysql') exit(2);

function checkRace(bool $ok,string $error): void {
    if (!$ok) throw new RuntimeException($error);
}
function sendRace(string $token,string $path,array $payload,?string $key=null): array {
    app('auth')->forgetGuards();
    $request=Request::create('/api/v1/'.$path,'POST',[],[],[],[
        'HTTP_ACCEPT'=>'application/json','HTTP_AUTHORIZATION'=>'Bearer '.$token,
        'HTTP_IDEMPOTENCY_KEY'=>$key,'CONTENT_TYPE'=>'application/json'
    ],json_encode($payload));
    $kernel=app(\Illuminate\Contracts\Http\Kernel::class);
    $result=$kernel->handle($request);
    $kernel->terminate($request,$result);
    $json=json_decode($result->getContent(), true);
    return [$result->status(),$json['data']['id']??null];
}
if (($argv[1]??null)==='worker') {
    $input=json_decode(trim(fgets(STDIN)),true,512,JSON_THROW_ON_ERROR);
    echo "READY\n"; flush();
    [$status]=sendRace(...$input);
    echo "RESULT $status\n";
    exit;
}
function contend(int $cycle,array $jobs): array {
    $workers=[];
    DB::beginTransaction();
    try {
        DB::table('crop_cycles')->where('id',$cycle)->lockForUpdate()->first();
        foreach ($jobs as $job) {
            $worker=new Process([PHP_BINARY,__FILE__,'worker'],base_path());
            $worker->setInput(json_encode($job)."\n");
            $worker->setTimeout(40);
            $worker->start();
            $workers[]=$worker;
        }
        foreach ($workers as $worker) checkRace($worker->waitUntil(fn ($type,$out)=>str_contains($out,'READY')),'Worker startup failed');
        usleep(200000);
        DB::commit();
        $results=[];
        foreach ($workers as $worker) {
            checkRace($worker->wait()===0 && preg_match('/RESULT (\d+)/',$worker->getOutput(),$m),'Worker failed');
            $results[]=(int)$m[1];
        }
        sort($results);
        echo implode('/', $results)."\n";
        return $results;
    } finally {
        if (DB::transactionLevel()) DB::rollBack();
        foreach ($workers as $worker) if ($worker->isRunning()) $worker->stop();
    }
}
$make=fn($role)=>User::create(['role'=>$role,'phone'=>'03'.random_int(100000000,999999999),'name'=>'Contention QA','password'=>bcrypt(Str::random(24)),'account_status'=>'active']);
$f=$make(User::FARMER);
$p=$make(User::PROVIDER);
$q=$make(User::PROVIDER);
try {
    $token=$f->createToken('contention')->plainTextToken;
    $farm=Farm::forceCreate(['user_id'=>$f->id,'name'=>'QA','location'=>'Test']);
    $field=$farm->fields()->create(['name'=>'Field','location'=>'Test','area'=>'1','area_unit'=>'acre']);
    $cycle=$field->cycles()->create();
    $cycle->forceFill(['crop'=>'Wheat','budget_pkr'=>'3000'])->save();
    $c=$cycle->id;
    $base="farms/$farm->id/fields/$field->id/cycles/$c";
    $create=function(...$args) {
        [$status,$id]=sendRace(...$args);
        checkRace($status===201 && $id,"Fixture {$args[1]} HTTP $status");
        return $id;
    };
    $date=today()->toDateString();
    $batch=fn($qty)=>$create($token,"$base/harvests",['quantity'=>$qty,'unit'=>'kg','harvest_date'=>$date,'submission_key'=>Str::uuid()]);
    $a=$batch('100');
    $b=$batch('50');
    $listing=$create($token,'marketplace/crop-listings',['harvest_id'=>$a,'advertised_quantity'=>'100','quantity_unit'=>'kg','location'=>'QA','publish'=>true]);
    $offer=fn($user)=>$create($user->createToken('contention')->plainTextToken,"marketplace/listings/$listing/offers",['quantity'=>'80','unit'=>'kg','price_pkr'=>'50','price_basis'=>'per_kg','valid_minutes'=>60,'submission_key'=>Str::uuid()]);
    $accept=fn($id)=>[$token,"marketplace/offers/$id/accept",['confirmed'=>true]];
    $out=contend($c,[$accept($offer($p)),$accept($offer($q))]);
    checkRace($out===[200,409],'Two competing offers must have one winner');
    $winner=DB::table('crop_offers')->where('listing_id',$listing)->where('status','accepted')->sole();
    $stock=fn()=>app(HarvestStock::class)->cycle($c);
    checkRace($stock()['reserved_kg']==='80.000','Duplicate reservation');
    $expense=$create($token,"$base/expenses",['category'=>'transport','expense_date'=>$date,'amount_pkr'=>'100.25','status'=>'actual','submission_key'=>Str::uuid()]);
    $sale=[$token,"sale-cycles/$c/sales",['buyer'=>'QA','sale_date'=>$date,'confirmed'=>true,'quantity'=>'40','unit'=>'kg',
        'price_pkr'=>'50','price_basis'=>'per_kg','offer_id'=>$winner->id,'costs_complete'=>false,
        'batches'=>[['harvest_id'=>$a,'quantity'=>'30','unit'=>'kg'],['harvest_id'=>$b,'quantity'=>'10','unit'=>'kg']],
        'costs'=>[['expense_id'=>$expense,'amount_pkr'=>'90.05']]],(string)Str::uuid()];
    checkRace(contend($c,[$sale,$sale])===[200,201],'Concurrent sale retry must replay the original');
    $saved=DB::table('sales')->where('crop_cycle_id',$c)->sole();
    checkRace(DB::table('sale_harvest_allocations')->where('sale_id',$saved->id)->count()===2,'Bad batch count');
    checkRace(DB::table('sale_expense_allocations')->where('sale_id',$saved->id)->sole()->amount_pkr==='90.05','Bad expense allocation');
    checkRace($stock()['sold_kg']==='40.000' && $stock()['reserved_kg']==='0.000' && $stock()['remaining_kg']==='110.000','Sale imbalance');
    $loss=fn()=>[$token,"$base/harvests/$a/losses",['quantity'=>'50','unit'=>'kg','loss_date'=>$date,'submission_key'=>Str::uuid()]];
    $out=contend($c,[$loss(),$loss()]);
    checkRace(in_array($out,[[201,409],[201,422]],true) && $stock()['remaining_kg']==='60.000','Competing losses must apply only once');
    echo "PASS reservations, atomic sale retries, two batches, cost and competing losses\n";
} finally {
    foreach ([$f,$p,$q] as $user) $user->tokens()->delete();
}
