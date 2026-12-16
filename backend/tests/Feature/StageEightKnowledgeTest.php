<?php

namespace Tests\Feature;

use App\Models\KnowledgeVersion;
use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Str;
use Tests\TestCase;

class StageEightKnowledgeTest extends TestCase
{
    use DatabaseTransactions;

    private const PATH = '/api/v1/knowledge/articles';

    private function actingAsUser(User $user): static
    {
        $this->app['auth']->forgetGuards();
        return $this->actingAs($user, 'web');
    }

    private function user(string $role): User
    {
        return User::create(['name'=>'Review','phone'=>'+92'.random_int(1000000000,9999999999),
            'role'=>$role,'account_status'=>'active','password'=>bcrypt(Str::random(28)),'must_change_password'=>false]);
    }

    public function test_review_pairing_availability_and_withdrawal(): void
    {
        $this->getJson(self::PATH)->assertUnauthorized();
        $admin=$this->user(User::ADMIN);
        $farmer=$this->user(User::FARMER);
        $provider=$this->user(User::PROVIDER);
        $this->actingAsUser($admin)->getJson(self::PATH)->assertForbidden();
        $form=['crop'=>'Rice','topic'=>'Planting','source'=>'Test fixture','body'=>'Reviewed example'];
        foreach (['en'=>'Rice planting','ur'=>'چاول کی کاشت'] as $language=>$title) {
            $this->actingAsUser($admin)->post('/admin/knowledge',$form+compact('title','language'))->assertRedirect();
            $id=KnowledgeVersion::whereTitle($title)->firstOrFail()->id;
            $ids[$language]=$id;
            $this->actingAsUser($provider)->getJson(self::PATH."/$id")->assertNotFound();
            $this->actingAsUser($provider)->get("/admin/knowledge/$id/preview")->assertRedirect('/admin/login');
            $this->actingAsUser($admin)->post("/admin/knowledge/$id/review_publish",
                ['revision'=>1,'review_date'=>today()->toDateString(),'confirm'=>true])->assertRedirect();
        }
        $en=$ids['en'];
        $ur=$ids['ur'];
        $this->actingAsUser($farmer)->getJson(self::PATH."/$en?language=ur")->assertOk()
            ->assertJsonPath('data.article',null)->assertJsonPath('data.languages',['en']);
        $pair=fn()=>$this->artisan('agrivision:pair-articles',['english'=>$en,'urdu'=>$ur,'admin'=>$admin->id])
            ->expectsConfirmation('Do these records represent the same article?', 'yes');
        $pair()->assertSuccessful();
        $pair()->assertFailed();
        $this->assertDatabaseHas('portal_events',['action'=>'articles_paired','target_id'=>$ur]);
        foreach ([$farmer,$provider] as $actor) {
            $this->actingAsUser($actor)->getJson(self::PATH.'?q=Rice&crop=Rice&topic=Planting&language=ur')
                ->assertOk()->assertJsonCount(1,'data.items')->assertJsonPath('data.items.0.id',$ur)
                ->assertJsonMissingPath('data.items.0.body')->assertJsonMissingPath('data.items.0.reviewer_id');
            $this->getJson(self::PATH."/$en?language=ur")->assertJsonPath('data.article.id',$ur);
            $this->getJson(self::PATH.'?q=missing')->assertJsonCount(0,'data.items');
            $this->getJson(self::PATH.'?page=0&language=fr')->assertUnprocessable();
        }
        $this->actingAsUser($admin)->post("/admin/knowledge/$ur/unpublish",
            ['revision'=>3,'reason'=>'Test withdrawal','confirm'=>true])->assertRedirect();
        $this->actingAsUser($farmer)->getJson(self::PATH."/$ur")->assertNotFound();
        $this->getJson(self::PATH."/$en?language=ur")->assertJsonPath('data.languages',['en']);
        $this->actingAsUser($admin)->post("/admin/knowledge/$en",$form+[
            'revision'=>2,'language'=>'en','title'=>'New draft','confirm'=>true])->assertRedirect();
        $this->actingAsUser($provider)->getJson(self::PATH."/$en")->assertNotFound();
    }
}
