<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Tests\TestCase;

class StageSevenAccessTest extends TestCase
{
    use DatabaseTransactions;

    private function account(string $role, bool $rotation = false): User
    {
        return User::create(['name'=>'Portal test','phone'=>'+92'.random_int(1000000000,9999999999),'role'=>$role,
            'password'=>Hash::make(Str::random(20)),'must_change_password'=>$rotation,'account_status'=>'active']);
    }

    public function test_access_rotation_and_real_overview(): void
    {
        $this->get('/admin')->assertRedirect('/admin/login');
        $this->actingAs($this->account(User::FARMER))->get('/admin/users')->assertForbidden();
        session()->flush();
        $admin=$this->account(User::ADMIN,true);
        $this->actingAs($admin)->get('/admin')->assertRedirect('/admin/password');
        $this->get('/admin/password')->assertOk()->assertSee('Current password');
        $admin->update(['must_change_password'=>false]);
        $this->get('/admin')->assertOk()->assertSee('Published language versions');
        $this->withSession(['admin_locale'=>'ur'])->get('/admin')->assertOk()
            ->assertSee('lang="en" dir="ltr"', false)->assertDontSee('/admin/locale', false);
        $this->post('/admin/locale')->assertNotFound();
    }

    public function test_account_suspension_stale_recovery_and_one_time_password(): void
    {
        $admin=$this->account(User::ADMIN);
        $user=$this->account(User::PROVIDER);
        $url="/admin/users/$user->id";
        $user->createToken('test');
        $this->actingAs($admin)->get($url)->assertOk()->assertSee('Assisted recovery');
        $v=['reason'=>'Verified directly','confirm'=>1,'revision'=>0];
        $this->post("$url/suspend",$v)->assertRedirect($url);
        $this->assertSame(0,$user->tokens()->count());
        $this->post("$url/suspend",$v)->assertConflict();
        $this->post("$url/recover",$v+['verified'=>1])->assertConflict();
        $v['revision']=1;
        $this->post("$url/reinstate",$v)->assertRedirect($url);
        $v['revision']=2;
        $res=$this->post("$url/recover",$v+['verified'=>1])->assertOk();
        $secret=$res->viewData('temporary');
        $this->assertTrue(Hash::check($secret,$user->fresh()->password));
        $this->assertTrue($user->fresh()->must_change_password);
        $this->get($url)->assertDontSee($secret);
        $this->assertStringNotContainsString($secret,DB::table('portal_events')->get()->toJson());
    }
}
