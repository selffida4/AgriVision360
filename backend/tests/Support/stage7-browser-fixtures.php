<?php

// Standalone browser fixtures only. Never bootstrap against the owner's application database.
use App\Models\KnowledgeVersion;
use App\Models\Listing;
use App\Models\User;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

if (PHP_SAPI !== 'cli' || getenv('DB_DATABASE') !== 'agrivision360_stage7_review' || getenv('DB_HOST') !== '127.0.0.1') { exit(2); }
require __DIR__.'/../../vendor/autoload.php';
$app=require __DIR__.'/../../bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();
if (DB::connection()->getDatabaseName()!=='agrivision360_stage7_review') { exit(2); }
$secret=trim(fgets(STDIN));
if (strlen($secret)<20) { exit(2); }
function account(string $role,string $name,?string $secret=null): User
{
    return User::create(['name'=>$name,'phone'=>'+92'.random_int(1000000000,9999999999),'password'=>Hash::make($secret??Str::random(30)),
        'role'=>$role,'account_status'=>'active','must_change_password'=>$role===User::ADMIN]);
}
$admin=account(User::ADMIN,'Review administrator',$secret);
$owner=account(User::FARMER,'Review farm');
$provider=account(User::PROVIDER,'Review equipment service');
$suspended=account(User::PROVIDER,'Review suspended account'); $suspended->update(['account_status'=>'suspended']);
$category=DB::table('listing_categories')->where('legacy_key','machinery_rental')->value('id');
$listing=Listing::forceCreate(['user_id'=>$provider->id,'category'=>'machinery_rental','listing_category_id'=>$category,'title'=>'Tractor for local hire','location'=>'Review district','price_pkr'=>'785.25','billing_unit'=>'per_hour','status'=>'active','first_activated_at'=>now(),'expires_at'=>now()->addDays(30)]);
$report=DB::table('market_reports')->insertGetId(['reporter_id'=>$owner->id,'target_type'=>'listing','target_id'=>$listing->id,'reason'=>'misleading_information','explanation'=>'Please review the equipment description.','submission_key'=>Str::uuid(),'created_at'=>now()]);
$intake=DB::table('market_report_intakes')->insertGetId(['report_id'=>$report,'actor_id'=>$owner->id,'received_at'=>now()]);
$userReport=DB::table('market_reports')->insertGetId(['reporter_id'=>$owner->id,'target_type'=>'user','target_id'=>$provider->id,'reason'=>'other','submission_key'=>Str::uuid(),'created_at'=>now()]);
$article=KnowledgeVersion::forceCreate(['article_group'=>Str::uuid(),'language'=>'en','title'=>'Harvest record keeping','crop'=>'Wheat','topic'=>'Planning','body'=>'Record each batch on its harvest date.','source'=>'Stage 7 browser fixture','status'=>'draft']);
function fixtureReport(string $type,int $id,int $reporter): int
{
    $report=DB::table('market_reports')->insertGetId(['reporter_id'=>$reporter,'target_type'=>$type,'target_id'=>$id,'reason'=>'other','submission_key'=>Str::uuid(),'created_at'=>now()]);
    DB::table('market_report_intakes')->insert(['actor_id'=>$reporter,'report_id'=>$report,'received_at'=>now()]);
    return $report;
}
$farm=DB::table('farms')->insertGetId(['user_id'=>$owner->id,'name'=>'Browser review farm','location'=>'Review district']);
$field=DB::table('fields')->insertGetId(['farm_id'=>$farm,'name'=>'North field','location'=>'Review district','area'=>'1','area_unit'=>'acre']);
$cycle=DB::table('crop_cycles')->insertGetId(['field_id'=>$field,'crop'=>'Wheat','status'=>'harvested']);
$batch=\App\Models\Harvest::forceCreate(['crop_cycle_id'=>$cycle,'harvest_date'=>today(),'quantity'=>'45.125','unit'=>'kg','quantity_kg'=>'45.125','submission_key'=>Str::uuid(),'submission_hash'=>hash('sha256',Str::random())]);
$crop=Listing::forceCreate(['user_id'=>$owner->id,'harvest_id'=>$batch->id,'category'=>'crop','listing_category_id'=>DB::table('listing_categories')->where('legacy_key','crop')->value('id'),'title'=>'Wheat from north field','location'=>'Review district','status'=>'active','first_activated_at'=>now(),'expires_at'=>now()->addDays(30)]);
$offer=DB::table('crop_offers')->insertGetId(['listing_id'=>$crop->id,'provider_id'=>$provider->id,'source'=>'in_app','status'=>'proposed','quantity'=>'2.25','unit'=>'kg','quantity_kg'=>'2.250','price_pkr'=>'34.50','price_basis'=>'per_kg','expires_at'=>now()->addHours(2)]);
$offerReport=fixtureReport('offer',$offer,$owner->id);
$missing=fixtureReport('offer',999999999,$provider->id);
$suspendedReport=fixtureReport('user',$suspended->id,$owner->id);
$historic=Listing::forceCreate(['user_id'=>$provider->id,'category'=>'machinery_rental','listing_category_id'=>$category,'title'=>'Archived rental advertisement','location'=>'Review district','status'=>'closed','moderation_state'=>'hidden']);
$inactive=DB::table('listing_categories')->where('active',false)->orderBy('id')->value('id')
    ?? DB::table('listing_categories')->insertGetId(['family'=>'services','name_en'=>'Inactive review category','name_ur'=>'غیر فعال زمرہ','active'=>false]);
$expense=DB::table('expenses')->insertGetId(['crop_cycle_id'=>$cycle,'amount_pkr'=>'2180.75','expense_date'=>today(),'category'=>'transport','phase'=>'selling','status'=>'actual','submission_key'=>Str::uuid(),'submission_hash'=>hash('sha256',Str::random())]);
$correction=DB::table('record_corrections')->insertGetId(['actor_id'=>$owner->id,'record_type'=>'expense','record_id'=>$expense,'before_values'=>json_encode(['amount_pkr'=>'2410.15']),'after_values'=>json_encode(['amount_pkr'=>'2180.75']),'created_at'=>now()]);
$photo='stage7-review/'.Str::uuid().'.png';
$bytes=file_get_contents(__DIR__.'/../../../docs/stage-7/verification/test-evidence.png');
\Illuminate\Support\Facades\Storage::disk('local')->put($photo,$bytes);
$image=DB::table('listing_images')->insertGetId(['listing_id'=>$listing->id,'path'=>$photo,'mime'=>'image/png','digest'=>hash('sha256',$bytes),'upload_key'=>Str::uuid()]);
$reviewed=$article->replicate(); $reviewed->article_group=Str::uuid();$reviewed->title='Review of field records';$reviewed->status='reviewed';$reviewed->review_hash=$reviewed->contentHash();$reviewed->reviewer_id=$admin->id;$reviewed->review_date=today();$reviewed->reviewed_at=now();$reviewed->save();
$retired=$article->replicate();$retired->article_group=Str::uuid();$retired->status='retired';$retired->title='Withdrawn field note';$retired->save();
echo json_encode(['admin'=>$admin->phone,'owner'=>$owner->id,'provider'=>$provider->id,'suspended'=>$suspended->id,'report'=>$report,'userReport'=>$userReport,'article'=>$article->id,'intake'=>$intake,'category'=>$category,
    'adminId'=>$admin->id,'image'=>$image,'offerReport'=>$offerReport,'missing'=>$missing,'suspendedReport'=>$suspendedReport,'historic'=>$historic->id,'inactive'=>$inactive,'correction'=>$correction,'reviewed'=>$reviewed->id,'retired'=>$retired->id],JSON_THROW_ON_ERROR);
