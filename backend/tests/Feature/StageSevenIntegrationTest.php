<?php

namespace Tests\Feature;

use App\Models\Harvest;
use App\Models\Listing;
use App\Models\User;
use App\Services\AdminAccounts;
use App\Services\HarvestStock;
use App\Services\PortalModeration;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\TestCase;

class StageSevenIntegrationTest extends TestCase
{
    use DatabaseTransactions;

    private function user(string $role): User
    {
        return User::create(['role'=>$role,'name'=>'QA account','account_status'=>'active','phone'=>'+92'.random_int(1000000000,9999999999),'password'=>bcrypt(Str::random(24))]);
    }

    private function api(string $method,string $path,string $token,array $data=[])
    {
        $this->app['auth']->forgetGuards();
        return $this->json($method,'/api/v1'.$path,$data,['Authorization'=>'Bearer '.$token]);
    }

    public function test_real_harvest_reservation_survives_admin_removal_and_active_participant_can_cancel(): void
    {
        $admin=$this->user(User::ADMIN); $farmer=$this->user(User::FARMER); $provider=$this->user(User::PROVIDER);
        $token=$provider->createToken('QA')->plainTextToken;
        $farm=DB::table('farms')->insertGetId(['user_id'=>$farmer->id,'name'=>'QA','location'=>'QA']);
        $field=DB::table('fields')->insertGetId(['farm_id'=>$farm,'name'=>'QA','location'=>'QA','area'=>'1','area_unit'=>'acre']);
        $cycle=DB::table('crop_cycles')->insertGetId(['field_id'=>$field,'crop'=>'Wheat','status'=>'harvested']);
        $batch=Harvest::forceCreate(['crop_cycle_id'=>$cycle,'harvest_date'=>today(),'quantity'=>'60.125','unit'=>'kg','quantity_kg'=>'60.125','submission_key'=>Str::uuid(),'submission_hash'=>hash('sha256',Str::random())]);
        $listing=Listing::forceCreate(['user_id'=>$farmer->id,'harvest_id'=>$batch->id,'category'=>'crop','title'=>'QA harvest','location'=>'QA','status'=>'active','expires_at'=>now()->addDay()]);
        $offer=DB::table('crop_offers')->insertGetId(['listing_id'=>$listing->id,'provider_id'=>$provider->id,'source'=>'in_app','status'=>'accepted','quantity'=>'20.125','unit'=>'kg','quantity_kg'=>'20.125','price_pkr'=>'21.21','price_basis'=>'per_kg','expires_at'=>now()->addHour()]);
        $report=DB::table('market_reports')->insertGetId(['target_type'=>'listing','target_id'=>$listing->id,'reporter_id'=>$provider->id,'reason'=>'other','submission_key'=>Str::uuid(),'created_at'=>now()]);
        $service=app(PortalModeration::class);
        $stock=fn()=>app(HarvestStock::class)->batch($batch)['remaining_kg'];
        $this->api('GET',"/marketplace/listings/$listing->id",$token)->assertOk()->assertJsonPath('data.remaining_kg','40.000');
        $service->decide($admin,$report,'remove','Validated target',$service->context(DB::table('market_reports')->find($report))['stamp']);
        $this->api('GET',"/marketplace/listings/$listing->id",$token)->assertNotFound();
        $this->api('GET','/marketplace/notifications',$token)->assertOk()->assertJsonFragment(['moderation_action'=>'remove','report_reason'=>'other','destination_type'=>'offer','destination_id'=>$offer]);
        $this->assertSame('40.000',$stock());
        $this->api('GET',"/marketplace/offers/$offer",$token)->assertOk()->assertJsonPath('data.can_cancel',true);
        $this->api('POST',"/marketplace/offers/$offer/cancel",$token,['confirmed'=>true])->assertOk();
        $this->assertSame('60.125',$stock());
    }

    public function test_suspension_token_revocation_and_assisted_recovery_require_fresh_credentials(): void
    {
        $admin=$this->user(User::ADMIN); $person=$this->user(User::FARMER);
        $service=app(AdminAccounts::class); $old=$person->createToken('QA')->plainTextToken;
        $service->change($admin,$person->id,'suspend','Review',0);
        $this->api('GET','/me',$old)->assertUnauthorized();
        $service->change($admin,$person->id,'reinstate','Approved review',1);
        $this->api('GET','/me',$old)->assertUnauthorized();
        [, $temporary]=$service->change($admin,$person->id,'recover','Direct contact confirmed',2);
        $token=$this->postJson('/api/v1/auth/login',['identifier'=>$person->phone,'password'=>$temporary])->assertOk()->json('data.token');
        $this->api('GET','/marketplace/options',$token)->assertForbidden()->assertJsonPath('code','password_change_required');
        $new=Str::random(24);
        $this->api('POST','/auth/password/change',$token,['current_password'=>$temporary,'password'=>$new,'password_confirmation'=>$new])->assertOk();
        $this->api('GET','/me',$token)->assertUnauthorized();
    }

    public function test_mobile_report_intake_and_directory_filters_share_records_without_a_penalty(): void
    {
        $admin=$this->user(User::ADMIN);
        $farmer=$this->user(User::FARMER);
        $provider=$this->user(User::PROVIDER);
        $token=$farmer->createToken('QA')->plainTextToken;
        $listing=Listing::forceCreate(['user_id'=>$provider->id,'category'=>'machinery_rental','title'=>'Rental equipment',
            'location'=>'QA','status'=>'active','expires_at'=>now()->addDays(5)]);
        foreach (\App\Services\MarketReportIntake::REASONS as $reason) {
            $input=['target_type'=>'listing','target_id'=>$listing->id,'reason'=>$reason,'submission_key'=>(string)Str::uuid()];
            $id=$this->api('POST','/marketplace/reports',$token,$input)->assertCreated()->json('data.id');
            $this->api('POST','/marketplace/reports',$token,$input)->assertOk()->assertJsonPath('data.id',$id);
            $this->assertDatabaseHas('market_report_intakes',['report_id'=>$id,'actor_id'=>$farmer->id]);
        }
        $this->assertNull($listing->fresh()->moderation_state);
        $this->assertTrue($provider->fresh()->isActive());
        $this->actingAs($admin,'web')->get('/admin/reports?target_type=listing&q='.$id)->assertOk()->assertSee('#'.$id);
    }

    public function test_mobile_category_options_follow_admin_writes_and_keep_billing_identifiers(): void
    {
        $admin=$this->user(User::ADMIN);
        $provider=$this->user(User::PROVIDER);
        $token=$provider->createToken('QA')->plainTextToken;
        $names=['name_en'=>'Irrigation equipment','name_ur'=>'آبپاشی کا سامان'];
        $this->actingAs($admin,'web')->post('/admin/settings/categories',$names+['active'=>1,'family'=>'machinery_rental'])->assertRedirect();
        $id=DB::table('listing_categories')->where($names)->value('id');
        $this->api('GET','/marketplace/options',$token)->assertOk()->assertJsonFragment($names)
            ->assertJsonPath('data.billing_units.machinery_rental',['per_hour','per_day','per_acre']);
        $this->actingAs($admin,'web')->post("/admin/settings/categories/$id/deactivate",[
            'confirm'=>1,'reason'=>'No current use','revision'=>0,
        ])->assertRedirect();
        $this->api('GET','/marketplace/options',$token)->assertOk()->assertJsonMissing($names);
    }

    public function test_stale_account_change_has_a_separate_safe_audit_outcome(): void
    {
        $admin=$this->user(User::ADMIN);
        $farmer=$this->user(User::FARMER);
        $this->actingAs($admin,'web')->postJson("/admin/users/$farmer->id/suspend",[
            'reason'=>'Operator context', 'revision'=>99, 'confirm'=>true,
        ])->assertConflict();
        $this->assertTrue($farmer->fresh()->isActive());
        $this->assertDatabaseHas('portal_rejections',[
            'actor_id'=>$admin->id,'target_id'=>$farmer->id,'action'=>'admin.users.change','outcome'=>'conflict',
        ]);
        $this->get('/admin/settings/activity?outcome=conflict')->assertOk()->assertSee('Account operation');
    }

    public function test_provision_later_admin_and_controlled_lost_credential_recovery(): void
    {
        foreach (['First review administrator','Second review administrator'] as $name) {
            $phone='+92'.random_int(1000000000,9999999999); $password=Str::random(24);
            $this->artisan('agrivision:create-admin')->expectsQuestion('Administrator full name',$name)
                ->expectsQuestion('Registered phone number',$phone)->expectsQuestion('Email, if available',null)
                ->expectsQuestion('Initial password',$password)->expectsQuestion('Confirm initial password',$password)->assertSuccessful();
            $account=User::where('phone',$phone)->firstOrFail();
            $this->assertTrue($account->must_change_password);
        }
        $temporary=Str::random(24);
        $this->artisan('agrivision:recover-admin')->expectsQuestion('Registered administrator phone',$phone)
            ->expectsQuestion('Temporary password',$temporary)->expectsQuestion('Confirm temporary password',$temporary)->expectsQuestion('Deployment recovery reason','Verified deployment recovery')->assertSuccessful();
        $this->assertDatabaseHas('admin_activity_logs',['target_id'=>$account->id,'action'=>'deployment_admin_recovery']);
        $this->post('/admin/login',['identifier'=>$phone,'password'=>$temporary])->assertRedirect('/admin/password');
        $this->postJson('/api/v1/auth/register',['role'=>User::ADMIN])->assertUnprocessable();
        $this->assertStringNotContainsString($temporary,DB::table('admin_activity_logs')->get()->toJson());
    }
}
