<?php

namespace Tests\Feature;

use App\Models\KnowledgeVersion;
use App\Models\Listing;
use App\Models\User;
use App\Services\PortalModeration;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\TestCase;

class StageSevenOperationsTest extends TestCase
{
    use DatabaseTransactions;
    private User $admin;
    protected function setUp(): void
    {
        parent::setUp();
        $this->admin=$this->user(User::ADMIN);
        $this->actingAs($this->admin);
    }
    private function user(string $role): User
    {
        return User::create(['role'=>$role,'account_status'=>'active','name'=>'QA '.Str::random(6),'phone'=>'+92'.random_int(1000000000,9999999999),'password'=>bcrypt(Str::random(16))]);
    }
    private function report(string $type,int $id,int $reporter): int
    {
        $report=DB::table('market_reports')->insertGetId(['target_type'=>$type,'target_id'=>$id,'reason'=>'spam','submission_key'=>(string)Str::uuid(),'reporter_id'=>$reporter,'created_at'=>now()]);
        DB::table('market_report_intakes')->insert(['report_id'=>$report,'actor_id'=>$reporter,'received_at'=>now()]);
        return $report;
    }
    private function decide(int $id,string $action)
    {
        $context=app(PortalModeration::class)->context(DB::table('market_reports')->find($id));
        return $this->post("/admin/reports/$id/decision",['action'=>$action,'stamp'=>$context['stamp'],'reason'=>'Reviewed evidence','confirm'=>1]);
    }
    public function test_removal_and_followup_keep_original_decision_and_reservations(): void
    {
        $owner=$this->user(User::PROVIDER);
        $reporter=$this->user(User::FARMER);
        $listing=Listing::forceCreate(['user_id'=>$owner->id,'category'=>'machinery_sales','title'=>'QA equipment','location'=>'QA','status'=>'active','expires_at'=>now()->addDay()]);
        foreach (['proposed','accepted'] as $status) {
            DB::table('crop_offers')->insert(['listing_id'=>$listing->id,'provider_id'=>$reporter->id,'source'=>'in_app','status'=>$status,'quantity'=>'1.005','unit'=>'kg','quantity_kg'=>'1.005','price_pkr'=>'10.01','price_basis'=>'per_kg','expires_at'=>now()->addHour()]);
        }
        $id=$this->report('listing',$listing->id,$reporter->id);
        $this->get('/admin/reports')->assertOk()->assertSee('spam');
        $this->get("/admin/reports/$id")->assertOk()->assertSee('QA equipment')->assertSee('No attachment');
        $this->assertTrue(Listing::discoverable($reporter)->whereKey($listing->id)->exists());
        $this->decide($id,'remove')->assertRedirect();
        $this->assertFalse(Listing::discoverable($reporter)->whereKey($listing->id)->exists());
        $this->assertDatabaseHas('crop_offers',['listing_id'=>$listing->id,'status'=>'ended','ended_reason'=>'listing_removed']);
        $this->assertDatabaseHas('crop_offers',['listing_id'=>$listing->id,'status'=>'accepted','quantity_kg'=>'1.005']);
        $this->assertEquals(2,DB::table('market_notifications')->where('event','listing_moderated')->count());
        $this->decide($id,'remove')->assertConflict();
        $this->decide($id,'restore_listing')->assertRedirect();
        $this->assertDatabaseHas('market_reports',['id'=>$id,'decision'=>'remove']);
        $this->assertDatabaseHas('crop_offers',['listing_id'=>$listing->id,'status'=>'ended']);
        $this->assertTrue(Listing::discoverable($reporter)->whereKey($listing->id)->exists());
        $this->assertEquals(2,DB::table('portal_events')->where('report_id',$id)->count());
    }

    public function test_missing_and_user_targets_restrict_actions(): void
    {
        $owner=$this->user(User::FARMER);
        $missing=$this->report('offer',999999,$owner->id);
        $this->get("/admin/reports/$missing")->assertOk()->assertSee('Target unavailable');
        $this->decide($missing,'suspend')->assertConflict();
        $this->decide($missing,'dismiss')->assertRedirect();
        $id=$this->report('user',$owner->id,$this->admin->id);
        $this->decide($id,'remove')->assertConflict();
        $this->decide($id,'suspend')->assertRedirect();
        $this->assertFalse($owner->fresh()->isActive());
        $this->decide($id,'reinstate')->assertRedirect();
        $this->assertTrue($owner->fresh()->isActive());
    }

    public function test_category_guard_stale_state_and_fixed_rules(): void
    {
        $this->get('/admin/settings')->assertOk()->assertSee('Fixed system rules');
        $data=['family'=>'machinery_sales','name_en'=>'Review label','name_ur'=>'نمونہ زمرہ','active'=>1];
        $this->post('/admin/settings/categories',$data)->assertRedirect();
        $id=DB::table('listing_categories')->where('name_en',$data['name_en'])->value('id');
        $this->post('/admin/settings/categories',$data)->assertSessionHasErrors(['name_en','name_ur']);
        $this->post("/admin/settings/categories/$id",$data+['revision'=>0])->assertSessionHasErrors(['family','active']);
        $owner=$this->user(User::PROVIDER);
        $listing=Listing::forceCreate(['user_id'=>$owner->id,'category'=>'machinery_sales','listing_category_id'=>$id,'title'=>'QA','location'=>'QA','status'=>'active','moderation_state'=>'hidden','expires_at'=>now()->addDay()]);
        $v=['revision'=>0,'confirm'=>1,'reason'=>'Label change'];
        $this->post("/admin/settings/categories/$id/deactivate",$v)->assertSessionHasErrors('category');
        $listing->forceFill(['status'=>'paused'])->save();
        $this->post("/admin/settings/categories/$id/deactivate",$v)->assertRedirect();
        $this->post("/admin/settings/categories/$id/activate",$v)->assertConflict();
        $v['revision']=1;
        $this->post("/admin/settings/categories/$id/activate",$v)->assertRedirect();
        $this->assertSame('paused',$listing->fresh()->status);
        $this->post('/admin/settings',['kg_per_maund'=>'50'])->assertMethodNotAllowed();
    }

    public function test_english_portal_preserves_original_urdu_content_and_review_language(): void
    {
        $form=['title'=>'فصل کی کٹائی','topic'=>'منصوبہ بندی','crop'=>'گندم','language'=>'ur',
            'body'=>'کٹائی کی تاریخ درج کریں۔','source'=>'کسان کی تحریر'];
        $this->get('/admin/knowledge/create')->assertOk()->assertSee('New article')->assertSee('Urdu')
            ->assertDontSee('name="locale"',false);
        $this->post('/admin/knowledge',$form)->assertRedirect();
        $article=KnowledgeVersion::where('title',$form['title'])->firstOrFail();
        $this->get("/admin/knowledge/$article->id/preview")->assertOk()->assertSee('Protected preview')
            ->assertSee('lang="en" dir="ltr"',false)->assertSee($form['body'])->assertSee($form['source']);
        $this->post("/admin/knowledge/$article->id/review_publish",[
            'confirm'=>1,'review_date'=>today()->toDateString(),'revision'=>$article->revision,
        ])->assertRedirect();
        $this->assertDatabaseHas('knowledge_versions', $form+['status'=>'published']);
        $invalid=$this->postJson('/admin/knowledge',['language'=>'ur']);
        $invalid->assertUnprocessable()->assertJsonValidationErrors('title');
        $this->assertStringContainsString('required',$invalid->json('errors.title.0'));
    }

    public function test_review_integrity_escaping_retirement_and_safe_activity_projection(): void
    {
        $form=['title'=>'Stage seven review','topic'=>'Harvesting','crop'=>'Rice','language'=>'en','body'=>'A literal <tag>','source'=>'QA source document'];
        $this->post('/admin/knowledge',$form)->assertRedirect();
        $a=KnowledgeVersion::where('title',$form['title'])->firstOrFail();
        $url="/admin/knowledge/$a->id";
        $this->get("$url/edit")->assertOk();
        $this->get("$url/preview")->assertOk()->assertSee('&lt;tag&gt;',false);
        $v=['revision'=>1,'confirm'=>1];
        $this->post("$url/publish",$v)->assertConflict();
        $this->post("$url/review",$v+['review_date'=>now()->addDay()->toDateString()])->assertSessionHasErrors('review_date');
        $this->post("$url/review",$v+['review_date'=>now()->toDateString()])->assertRedirect();
        $this->assertFalse(KnowledgeVersion::published()->whereKey($a->id)->exists());
        $this->post("$url/publish",['revision'=>2,'confirm'=>1])->assertRedirect();
        $this->assertTrue(KnowledgeVersion::published()->whereKey($a->id)->exists());
        $form['title']='Corrected version'; $form['revision']=3;
        $this->post($url,$form)->assertSessionHasErrors('confirm');
        $this->post($url,$form+['confirm'=>1])->assertRedirect();
        $this->assertNull($a->fresh()->review_hash);
        $this->assertFalse(KnowledgeVersion::published()->whereKey($a->id)->exists());
        $this->post("$url/retire",['revision'=>4,'confirm'=>1,'reason'=>'Retire version'])->assertRedirect();
        $this->get("$url/edit")->assertOk()->assertDontSee('Save draft');
        $this->get('/admin/settings/activity')->assertOk()->assertSee('article_edited');
        $event=DB::table('portal_events')->where('target_type','article')->where('target_id',$a->id)->first();
        $this->get('/admin/settings/activity/portal/'.$event->id)->assertOk()->assertDontSee('QA source document');
        $this->get('/admin/knowledge')->assertOk()->assertSee('Corrected version');
    }
}
