<?php
namespace Tests\Feature;

use App\Models\User;
use App\Services\AccountRetention;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\TestCase;

class StageEightRetentionTest extends TestCase
{
    use DatabaseTransactions;

    public function test_consent_recheck_and_financial_history(): void
    {
        $make = fn ($role) => User::create(['name'=>'Private', 'phone'=>'+92'.random_int(1000000000,9999999999),
            'password'=>bcrypt(Str::random(30)), 'role'=>$role, 'account_status'=>'active']);
        $admin = $make(User::ADMIN)->id;
        $user = $make(User::FARMER);
        $id = $user->id;
        $run = fn ($target,$actor) => $this->artisan('agrivision:anonymize',['user'=>$target,'admin'=>$actor]);
        $run($admin,$admin)->assertFailed();
        $run($id,$id)->assertFailed();
        $farm = DB::table('farms')->insertGetId(['user_id'=>$id,'name'=>'Private','location'=>'Private']);
        $field = DB::table('fields')->insertGetId(['farm_id'=>$farm,'name'=>'Private','location'=>'Private','area'=>1,'area_unit'=>'acre']);
        $cycle = DB::table('crop_cycles')->insertGetId(['field_id'=>$field,'crop'=>'Private']);
        $run($id,$admin)->assertFailed();
        DB::table('crop_cycles')->where('id',$cycle)->update(['status'=>'completed']);
        $record = json_encode(['buyer'=>'Private','amount'=>'170.05']);
        $sale = DB::table('sales')->insertGetId(['farmer_id'=>$id,'crop_cycle_id'=>$cycle,'sale_date'=>today(),
            'quantity'=>'1','unit'=>'kg','quantity_kg'=>'1','price_basis'=>'per_kg','price_pkr'=>'170.05','buyer'=>'Private',
            'gross_pkr'=>'170.05','costs_complete'=>true,'receipt'=>$record,'submission_key'=>Str::uuid(),'submission_hash'=>hash('sha256',$record)]);
        DB::table('sale_audits')->insert(['sale_id'=>$sale,'actor_id'=>$id,'action'=>'correct','reason'=>'Private',
            'before_values'=>$record,'after_values'=>$record,'created_at'=>now()]);
        $token = $user->createToken('QA')->plainTextToken;
        $question = "Irreversibly anonymize mobile account #$id?";
        $run($id,$admin)->expectsConfirmation($question,'no')->assertFailed();
        $service = app(AccountRetention::class);
        $preview = $service->review($id,$admin);
        DB::table('listings')->insert(['user_id'=>$id,'category'=>'crop','title'=>'Private','location'=>'Private','status'=>'paused']);
        try {
            $service->review($id,$admin,$preview);
            $this->fail('Must recheck newly opened obligations.');
        } catch (\DomainException $e) {
            $this->assertStringContainsString('listings',$e->getMessage());
        }
        $this->assertTrue($user->fresh()->isActive());
        DB::table('listings')->where('user_id',$id)->update(['status'=>'closed']);
        $run($id,$admin)->expectsConfirmation($question,'yes')->assertSuccessful();
        $run($id,$admin)->assertFailed();
        $this->withToken($token)->getJson('/api/v1/me')->assertUnauthorized();
        $this->assertSame(0,$user->tokens()->count());
        $this->assertNotSame($user->phone,$user->fresh()->phone);
        $this->assertSame('anonymized',$user->fresh()->account_status);
        $this->assertDatabaseHas('portal_events',['target_id'=>$id,'action'=>'anonymize','actor_id'=>$admin]);
        $this->assertDatabaseHas('sales',['id'=>$sale,'buyer'=>'Anonymized','gross_pkr'=>'170.05']);
        $audit = DB::table('sale_audits')->where('sale_id',$sale)->first();
        $this->assertStringNotContainsString('Private',json_encode($audit));
        $this->assertSame('170.05',json_decode($audit->after_values)->amount);
    }
}
