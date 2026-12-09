<?php

namespace Tests\Feature;

use App\Models\CropCycle;
use App\Models\Farm;
use App\Models\HarvestLoss;
use App\Models\Listing;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class HarvestTest extends TestCase
{
    use RefreshDatabase;

    private User $owner;

    private CropCycle $cycle;

    private string $path;

    private array $payload = [
        'quantity' => '2.000025', 'unit' => 'maund', 'harvest_date' => '2026-12-08',
        'submission_key' => 'test-harvest-00001', 'grade' => 'A', 'notes' => 'First cutting',
    ];

    protected function setUp(): void
    {
        parent::setUp();
        $this->owner = $this->account('03000000301', User::FARMER);
        Sanctum::actingAs($this->owner);
        $farm = new Farm(['name' => 'Test farm', 'location' => 'Test']);
        $farm->user_id = $this->owner->id;
        $farm->save();
        $field = $farm->fields()->create(['name' => 'Field', 'location' => 'Test', 'area' => '2', 'area_unit' => 'acre']);
        $this->cycle = $field->cycles()->create();
        $this->path = "/api/v1/farms/{$farm->id}/fields/{$field->id}/cycles/{$this->cycle->id}/harvests";
    }

    private function account(string $phone, string $role): User
    {
        return User::create(['name' => 'QA', 'phone' => $phone, 'role' => $role, 'password' => 'fixture', 'account_status' => 'active']);
    }

    public function test_loss_correction_and_reversal_restore_stock_exactly_once(): void
    {
        $batch = $this->postJson($this->path, [...$this->payload, 'quantity' => '100'])->assertCreated()->json('data.id');
        $url = $this->path.'/'.$batch.'/losses';
        $draft = ['quantity' => '5', 'unit' => 'maund', 'loss_date' => '2026-12-08', 'submission_key' => 'loss-000000000001'];
        $id = $this->postJson($url, $draft)->assertCreated()->assertJsonPath('balance.remaining_maund', '95')->json('data.id');
        $this->postJson($url, $draft)->assertOk()->assertJsonPath('balance.loss_kg', '200.000');
        $this->postJson($url, [...$draft, 'submission_key' => 'loss-000000000002', 'quantity' => '96'])->assertConflict();
        $this->assertDatabaseCount('harvest_losses', 1);
        $harvestEdit = $this->payload;
        unset($harvestEdit['submission_key']);
        $this->putJson($this->path.'/'.$batch, [...$harvestEdit, 'quantity' => '4', 'version' => 1])->assertConflict();
        $this->assertDatabaseCount('record_corrections', 0);
        unset($draft['submission_key']);
        $this->putJson($url.'/'.$id, [...$draft, 'quantity' => '4.5', 'version' => 1])->assertOk()->assertJsonPath('balance.remaining_maund', '95.5');
        $this->getJson($this->path)->assertOk()->assertJsonPath('balance.loss_kg', '180.000');
        $this->postJson("$url/$id/reverse", ['version' => 2])->assertOk()->assertJsonPath('balance.remaining_maund', '100');
        $this->postJson("$url/$id/reverse", ['version' => 2])->assertConflict();
        $this->getJson($url)->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.quantity', '4.5');
        $this->assertDatabaseCount('record_corrections', 2);
        Sanctum::actingAs($this->account('03000000304', User::FARMER));
        $this->getJson($url)->assertForbidden();
        $this->postJson("$url/$id/reverse", ['version' => 3])->assertForbidden();
    }

    public function test_crop_publication_checks_stock_and_preserves_the_asking_price_history_clock(): void
    {
        $this->cycle->forceFill(['crop' => 'wheat'])->save();
        $batch = $this->postJson($this->path, $this->payload)->assertCreated()->json('data.id');
        $url = '/api/v1/marketplace/crop-listings';
        $draft = ['harvest_id' => $batch, 'location' => 'Village', 'quantity_unit' => 'kg', 'advertised_quantity' => '80.002', 'publish' => true];
        $this->postJson($url, $draft)->assertUnprocessable()->assertJsonValidationErrors('advertised_quantity');
        $draft['advertised_quantity'] = '80.001';
        $listing = $this->postJson($url, $draft)->assertCreated()->assertJsonPath('data.price_pkr', null)->json('data');
        $this->postJson($url, $draft)->assertConflict();
        $this->putJson($url.'/'.$listing['id'], [...$draft, 'price_pkr' => '123.45', 'billing_unit' => 'per_kg'])->assertOk()
            ->assertJsonPath('data.price_pkr', '123.45')->assertJsonPath('data.first_activated_at', $listing['first_activated_at']);
        $this->assertDatabaseCount('listings', 1);
        $route = '/api/v1/marketplace/listings/'.$listing['id'];
        $this->postJson($route.'/pause')->assertOk();
        $this->travel(14)->days();
        $this->postJson($route.'/resume')->assertOk()->assertJsonPath('data.expires_at', $listing['expires_at']);
        $this->getJson($route)->assertOk()->assertJsonPath('data.stale_price', true)->assertJsonPath('data.remaining_kg', '80.001');
        $this->postJson($route.'/close')->assertOk();
        Sanctum::actingAs($this->account('03000000455', User::PROVIDER));
        $this->getJson($route)->assertNotFound();
    }

    public function test_price_edit_after_loss_accepts_equivalent_decimal_but_checks_a_changed_quantity(): void
    {
        $this->cycle->forceFill(['crop' => 'wheat'])->save();
        $batch = $this->postJson($this->path, $this->payload)->assertCreated()->json('data.id');
        $input = ['harvest_id' => $batch, 'location' => 'Review field', 'quantity_unit' => 'kg',
            'advertised_quantity' => '80.00', 'publish' => true];
        $url = '/api/v1/marketplace/crop-listings';
        $listing = $this->postJson($url, $input)->assertCreated()->json('data');
        $this->postJson($this->path.'/'.$batch.'/losses', [
            'quantity' => '10', 'unit' => 'kg', 'loss_date' => '2026-12-09', 'submission_key' => 'price-edit-loss-001',
        ])->assertCreated();

        $edit = [...$input, 'publish' => false, 'advertised_quantity' => '80', 'price_pkr' => '125.50', 'billing_unit' => 'per_kg'];
        $this->putJson($url.'/'.$listing['id'], $edit)->assertOk()
            ->assertJsonPath('data.advertised_quantity', '80.00')->assertJsonPath('data.price_pkr', '125.50')
            ->assertJsonPath('data.expires_at', $listing['expires_at']);
        $this->putJson($url.'/'.$listing['id'], [...$edit, 'advertised_quantity' => '79.999'])
            ->assertUnprocessable()->assertJsonValidationErrors('advertised_quantity');
        $this->putJson($url.'/'.$listing['id'], [...$edit, 'advertised_quantity' => '70.001'])
            ->assertOk()->assertJsonPath('data.advertised_quantity', '70.001');
    }

    public function test_crop_enquiry_preserves_stock_and_blocks_new_enquiries_at_zero(): void
    {
        $this->cycle->forceFill(['crop' => 'rice'])->save();
        $batch = $this->postJson($this->path, $this->payload)->assertCreated()->json('data.id');
        $listing = $this->postJson('/api/v1/marketplace/crop-listings', ['harvest_id' => $batch, 'location' => 'Farm',
            'advertised_quantity' => '2.000025', 'quantity_unit' => 'maund', 'publish' => true])->assertCreated()->json('data.id');
        $provider = $this->account('03000000397', User::PROVIDER);
        Sanctum::actingAs($provider);
        $url = "/api/v1/marketplace/listings/$listing/enquiries";
        $input = ['quantity' => '2.000025', 'unit' => 'maund', 'price_pkr' => '135.10', 'price_basis' => 'per_kg', 'submission_key' => (string) Str::uuid()];
        $enquiry = $this->postJson($url, $input)->assertCreated()->json('data.id');
        Sanctum::actingAs($this->owner);
        $this->getJson($this->path)->assertJsonPath('balance.remaining_kg', '80.001');
        $this->postJson("/api/v1/marketplace/enquiries/$enquiry/respond", ['response' => 'Available today'])->assertOk();
        $this->assertDatabaseHas('market_notifications', ['recipient_id' => $provider->id, 'event' => 'enquiry_response', 'target_id' => $enquiry]);
        $this->assertDatabaseHas('market_notifications', ['recipient_id' => $this->owner->id, 'event' => 'enquiry_received', 'target_id' => $enquiry]);
        $this->postJson($this->path.'/'.$batch.'/losses', ['quantity' => '80.001', 'unit' => 'kg', 'loss_date' => '2026-12-09', 'submission_key' => 'enquiry-check-loss-01'])->assertCreated();
        Sanctum::actingAs($provider);
        $this->postJson($url, [...$input, 'submission_key' => (string) Str::uuid()])->assertConflict();
        $this->postJson($url, $input)->assertOk()->assertJsonPath('data.id', $enquiry);
        $this->assertDatabaseCount('market_enquiries', 1);
        $this->getJson("/api/v1/marketplace/listings/$listing")->assertJsonPath('data.status', 'unavailable');
        Sanctum::actingAs($this->owner);
        $loss = DB::table('harvest_losses')->where('harvest_id', $batch)->value('id');
        $this->postJson($this->path."/$batch/losses/$loss/reverse", ['version' => 1])->assertOk();
        Sanctum::actingAs($provider);
        $this->getJson('/api/v1/marketplace/listings?available_only=1')->assertJsonPath('data.0.id', $listing)->assertJsonPath('data.0.remaining_kg', '80.001');
    }

    public function test_failed_acceptance_notification_rolls_back_reservation_and_history(): void
    {
        $this->cycle->forceFill(['crop' => 'rice'])->save();
        $batch = $this->postJson($this->path, $this->payload)->assertCreated()->json('data.id');
        $listing = $this->postJson('/api/v1/marketplace/crop-listings', ['harvest_id' => $batch, 'location' => 'QA', 'advertised_quantity' => '2', 'quantity_unit' => 'maund', 'publish' => true])->assertCreated()->json('data.id');
        Sanctum::actingAs($this->account('03000000391', User::PROVIDER));
        $offer = $this->postJson("/api/v1/marketplace/listings/$listing/offers", ['quantity' => '1', 'unit' => 'maund', 'price_pkr' => '7000', 'price_basis' => 'per_maund', 'valid_minutes' => 60, 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        Sanctum::actingAs($this->owner);
        DB::connection()->beforeExecuting(function (string $sql) {
            if (str_starts_with($sql, 'insert') && str_contains($sql, 'market_notifications')) {
                throw new \RuntimeException('Simulated notification write failure');
            }
        });
        $this->postJson("/api/v1/marketplace/offers/$offer/accept", ['confirmed' => true])->assertInternalServerError();
        $this->assertDatabaseHas('crop_offers', ['id' => $offer, 'status' => 'proposed']);
        $this->assertDatabaseMissing('crop_offer_history', ['offer_id' => $offer, 'status' => 'accepted']);
        $this->getJson($this->path)->assertJsonPath('balance.remaining_kg', '80.001')->assertJsonPath('balance.reserved_kg', '0.000');
    }

    public function test_manual_offer_provenance_expiry_and_recipient_scoped_notification_reads(): void
    {
        $this->cycle->forceFill(['crop' => 'rice'])->save();
        $batch = $this->postJson($this->path, $this->payload)->assertCreated()->json('data.id');
        $id = $this->postJson('/api/v1/marketplace/crop-listings', ['harvest_id' => $batch, 'location' => 'Farm', 'advertised_quantity' => '1', 'quantity_unit' => 'kg', 'publish' => true])->assertCreated()->json('data.id');
        $out = "/api/v1/marketplace/listings/$id/offers";
        $offers = '/api/v1/marketplace/offers';
        $notices = '/api/v1/marketplace/notifications';
        $terms = ['quantity' => '900', 'unit' => 'kg', 'price_pkr' => '25.50', 'price_basis' => 'per_kg', 'estimated_costs' => ['transport' => null, 'packaging' => '0.00'], 'submission_key' => (string) Str::uuid()];
        $this->postJson($out, [...$terms, 'valid_minutes' => 5])->assertUnprocessable();
        $manual = $this->postJson($out, $terms)->assertCreated()->json('data.id');
        $this->getJson("$offers/$manual")->assertJsonPath('data.source', 'manual')->assertJsonPath('data.estimated_costs.transport', null)->assertJsonPath('data.estimated_costs.packaging', '0.00');
        $this->postJson("$offers/$manual/accept", ['confirmed' => true])->assertConflict();
        $sp = $this->account('03000000393', User::PROVIDER);
        Sanctum::actingAs($sp);
        $this->getJson("$offers/$manual")->assertNotFound();
        $this->postJson($out, [...$terms, 'valid_minutes' => 1441])->assertUnprocessable();
        $offer = $this->postJson($out, [...$terms, 'submission_key' => (string) Str::uuid(), 'valid_minutes' => 15])->assertCreated()->json('data.id');
        $this->travel(16)->minutes();
        $this->getJson("$offers/$offer")->assertJsonPath('data.status', 'expired');
        $this->getJson("$offers/$offer")->assertJsonCount(2, 'data.history');
        $notice = $this->getJson($notices)->assertJsonCount(1, 'data')->assertJsonPath('data.0.event', 'offer_expired')->json('data.0.id');
        $time = $this->putJson("$notices/$notice/read")->assertOk()->json('data.read_at');
        $this->travel(1)->minute();
        $this->putJson("$notices/$notice/read")->assertJsonPath('data.read_at', $time);
        Sanctum::actingAs($this->owner);
        $this->putJson("$notices/$notice/read")->assertNotFound();
        $this->getJson("$offers/$manual")->assertJsonPath('data.status', 'proposed');
        $this->travel(24)->hours();
        $this->getJson("$offers/$manual")->assertJsonPath('data.status', 'expired');
        $this->getJson($this->path)->assertJsonPath('balance.reserved_kg', '0.000');
    }

    public function test_cancelling_an_accepted_offer_preserves_restrictions_and_expiry(): void
    {
        $this->cycle->forceFill(['crop' => 'rice'])->save();
        $batch = $this->postJson($this->path, $this->payload)->assertCreated()->json('data.id');
        $provider = $this->account('03000000392', User::PROVIDER);
        foreach (['closed', 'expired', 'removed', 'hidden', 'suspended'] as $restriction) {
            Sanctum::actingAs($this->owner);
            $listing = $this->postJson('/api/v1/marketplace/crop-listings', ['harvest_id' => $batch, 'advertised_quantity' => '1', 'quantity_unit' => 'kg', 'location' => 'Site', 'publish' => true])->assertCreated()->json('data');
            $id = $listing['id'];
            $path = "/api/v1/marketplace/listings/$id";
            Sanctum::actingAs($provider);
            $this->putJson("$path/favourite", ['saved' => true])->assertOk();
            $offer = $this->postJson("$path/offers", ['quantity' => '80.001', 'unit' => 'kg', 'price_basis' => 'per_kg', 'price_pkr' => '11.90', 'valid_minutes' => 20, 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
            $actions = "/api/v1/marketplace/offers/$offer";
            Sanctum::actingAs($this->owner);
            $this->postJson("$actions/accept", ['confirmed' => true])->assertOk();
            if ($restriction === 'closed') {
                $this->postJson("$path/close")->assertOk();
            } elseif ($restriction === 'expired') {
                $this->travel(31)->days();
            } elseif ($restriction === 'suspended') {
                $this->owner->forceFill(['account_status' => 'suspended'])->save();
            } else {
                DB::table('listings')->where('id', $id)->update(['status' => $restriction]);
            }
            Sanctum::actingAs($provider);
            $this->postJson("$actions/cancel", ['confirmed' => true])->assertOk()->assertJsonPath('data.remaining_kg', '80.001');
            $this->getJson($path)->assertNotFound();
            $this->getJson('/api/v1/marketplace/listings?saved=1')->assertJsonCount(0, 'data');
            $this->assertSame(substr($listing['expires_at'], 0, 10), substr((string) DB::table('listings')->where('id', $id)->value('expires_at'), 0, 10));
            $this->getJson($actions)->assertJsonPath('data.status', 'cancelled')->assertJsonCount(3, 'data.history');
            if ($restriction === 'suspended') {
                $this->owner->forceFill(['account_status' => 'active'])->save();
            }
        }
    }

    public function test_reserved_stock_visibility_actions_and_cancellation_restore_only_eligible_listings(): void
    {
        $this->cycle->forceFill(['crop' => 'rice'])->save();
        $batch = $this->postJson($this->path, $this->payload)->assertCreated()->json('data.id');
        $listing = $this->postJson('/api/v1/marketplace/crop-listings', ['harvest_id' => $batch, 'location' => 'Farm', 'advertised_quantity' => '80', 'quantity_unit' => 'kg', 'publish' => true])->assertCreated()->json('data');
        $path = '/api/v1/marketplace/listings/'.$listing['id'];
        $all = '/api/v1/marketplace/listings';
        $offers = '/api/v1/marketplace/offers';
        $provider = $this->account('03000000396', User::PROVIDER);
        Sanctum::actingAs($provider);
        $this->putJson("$path/favourite", ['saved' => true])->assertOk();
        $proposal = ['quantity' => '80.001', 'unit' => 'kg', 'price_pkr' => '910.25', 'price_basis' => 'per_kg', 'valid_minutes' => 45];
        $first = $this->postJson("$path/offers", [...$proposal, 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        $second = $this->postJson("$path/offers", [...$proposal, 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        Sanctum::actingAs($this->owner);
        $this->postJson("$offers/$first/accept", ['confirmed' => true])->assertOk()->assertJsonPath('data.remaining_kg', '0.000');
        $this->postJson("$offers/$second/accept", ['confirmed' => true])->assertConflict();
        $this->getJson($this->path)->assertJsonPath('balance.reserved_kg', '80.001');
        Sanctum::actingAs($provider);
        foreach ([$all, "$all?saved=1"] as $endpoint) {
            $this->getJson($endpoint)->assertJsonCount(1, 'data')->assertJsonPath('data.0.status', 'unavailable');
        }
        $this->getJson("$all?saved=1&available_only=1")->assertJsonCount(0, 'data');
        $this->getJson($path)->assertJsonPath('data.can_enquire', false)->assertJsonPath('data.can_propose', false)->assertJsonPath('data.advertised_quantity', '80');
        $this->postJson("$path/offers", [...$proposal, 'submission_key' => (string) Str::uuid()])->assertConflict();
        $this->postJson("$path/enquiries", ['submission_key' => (string) Str::uuid()])->assertConflict();
        $this->postJson("$offers/$first/cancel", ['confirmed' => true])->assertOk();
        $this->postJson("$offers/$first/cancel", ['confirmed' => true])->assertOk();
        $this->getJson("$all?available_only=1")->assertJsonCount(1, 'data')->assertJsonPath('data.0.remaining_kg', '80.001');
        $this->getJson($path)->assertJsonPath('data.expires_at', $listing['expires_at']);
        Sanctum::actingAs($this->owner);
        $this->postJson("$offers/$second/accept", ['confirmed' => true])->assertOk();
        $this->postJson("$path/pause")->assertOk();
        Sanctum::actingAs($provider);
        $this->postJson("$offers/$second/cancel", ['confirmed' => true])->assertOk();
        $this->getJson("$all?saved=1")->assertJsonCount(0, 'data');
        $this->getJson($path)->assertNotFound();
    }

    public function test_marketplace_batch_picker_uses_owned_editable_harvests_and_current_balance(): void
    {
        $picker = '/api/v1/marketplace/harvest-batches';
        $id = $this->postJson($this->path, $this->payload)->assertCreated()->json('data.id');
        $this->postJson($this->path.'/'.$id.'/losses', [
            'quantity' => '1.001', 'unit' => 'kg', 'loss_date' => '2026-12-08',
            'submission_key' => 'picker-loss-00000001',
        ])->assertCreated();
        $this->getJson($picker)->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.quantity', '2.000025')->assertJsonPath('data.0.unit', 'maund')
            ->assertJsonPath('data.0.balance.remaining_kg', '79.000')->assertJsonMissingPath('data.0.submission_key');
        Sanctum::actingAs($this->account('03000000305', User::FARMER));
        $this->getJson($picker)->assertOk()->assertJsonCount(0, 'data');
        Sanctum::actingAs($this->account('03000000306', User::PROVIDER));
        $this->getJson($picker)->assertForbidden();
        Sanctum::actingAs($this->owner);
        $this->cycle->forceFill(['status' => 'completed'])->save();
        $this->getJson($picker)->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_audit_and_loss_edit_roll_back_together_on_storage_failure(): void
    {
        $batch = $this->postJson($this->path, $this->payload)->assertCreated()->json('data.id');
        $url = $this->path.'/'.$batch.'/losses';
        $draft = ['quantity' => '5', 'unit' => 'kg', 'loss_date' => '2026-12-08', 'submission_key' => 'loss-000000000001'];
        $id = $this->postJson($url, $draft)->assertCreated()->json('data.id');
        HarvestLoss::updating(function () {
            throw new \RuntimeException('Injected rollback check');
        });
        $this->postJson("$url/$id/reverse", ['version' => 1])->assertServerError();
        $this->assertDatabaseHas('harvest_losses', ['id' => $id, 'reversed_at' => null, 'version' => 1]);
        $this->assertDatabaseCount('record_corrections', 0);
    }

    public function test_batches_round_trip_retries_and_corrections(): void
    {
        $id = $this->postJson($this->path, $this->payload)->assertCreated()->assertJsonPath('data.quantity_kg', '80.001')->json('data.id');
        $this->postJson($this->path, $this->payload)->assertOk()->assertJsonPath('data.id', $id);
        $this->postJson($this->path, [...$this->payload, 'quantity' => '3'])->assertConflict();
        $this->assertDatabaseCount('harvests', 1);
        $this->postJson($this->path, [...$this->payload, 'quantity' => '1.004', 'unit' => 'kg', 'submission_key' => 'test-harvest-00002'])->assertCreated();
        $this->getJson($this->path)->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('balance.remaining_kg', '81.005');
        $this->getJson($this->path.'/'.$id)->assertOk()->assertJsonPath('data.quantity', '2.000025')->assertJsonPath('data.grade', 'A');
        $correction = $this->payload;
        unset($correction['submission_key']);
        $correction = [...$correction, 'quantity' => '3', 'version' => 1];
        $this->putJson($this->path.'/'.$id, $correction)->assertOk()->assertJsonPath('data.version', 2);
        $this->putJson($this->path.'/'.$id, $correction)->assertConflict();
        $this->getJson($this->path.'/'.$id)->assertOk()->assertJsonPath('corrections.0.before_kg', '80.001')->assertJsonPath('corrections.0.after_kg', '120.000');
        $this->getJson(substr($this->path, 0, -9))->assertOk()->assertJsonPath('data.recorded_harvest_kg', '121.004');
    }

    public function test_competing_loss_writer_must_recheck_committed_stock_on_mysql(): void
    {
        $db = DB::class;
        $primary = $db::getDefaultConnection();
        if ($db::connection()->getDriverName() !== 'mysql') {
            $this->markTestSkipped('InnoDB row locks required.');
        }
        $settings = config('database.connections.'.$primary);
        config(['database.connections.loss_first' => $settings, 'database.connections.loss_second' => $settings]);
        $db::setDefaultConnection('loss_first');
        $farmer = $this->account('03000000399', User::FARMER);
        Sanctum::actingAs($farmer);
        $farm = Farm::forceCreate(['name' => 'Race', 'location' => 'Test', 'user_id' => $farmer->id]);
        $field = $farm->fields()->create(['name' => 'Test', 'location' => 'Test', 'area' => '1', 'area_unit' => 'acre']);
        $cycle = $field->cycles()->create();
        $path = "/api/v1/farms/$farm->id/fields/$field->id/cycles/$cycle->id/harvests";
        $batch = $this->postJson($path, [...$this->payload, 'quantity' => '10', 'unit' => 'kg'])->assertCreated()->json('data.id');
        $url = "$path/$batch/losses";
        $second = $db::connection('loss_second');
        $second->statement('SET SESSION innodb_lock_wait_timeout = 1');
        $blocked = false;
        try {
            $this->assertTrue($second->table('harvests')->where('id', $batch)->exists());
            HarvestLoss::creating(function () use ($second, $batch, &$blocked) {
                try {
                    $second->transaction(fn () => $second->table('harvests')->where('id', $batch)->lockForUpdate()->first());
                } catch (QueryException $e) {
                    $this->assertSame(1205, $e->errorInfo[1]);
                    $blocked = true;
                }
            });
            $draft = ['quantity' => '7', 'unit' => 'kg', 'loss_date' => '2026-12-08', 'submission_key' => 'concurrent-loss-01'];
            $this->postJson($url, $draft)->assertCreated();
            $this->assertTrue($blocked);
            $db::setDefaultConnection('loss_second');
            $this->postJson($url, [...$draft, 'submission_key' => 'concurrent-loss-02'])->assertConflict();
            $this->getJson($url)->assertOk()->assertJsonPath('balance.remaining_kg', '3.000');
        } finally {
            $db::setDefaultConnection('loss_first');
            $db::table('harvest_losses')->where('harvest_id', $batch)->delete();
            $db::table('harvests')->where('id', $batch)->delete();
            $cycle->delete();
            $field->delete();
            $farm->delete();
            $farmer->delete();
            $db::setDefaultConnection($primary);
            $db::purge('loss_first');
            $db::purge('loss_second');
        }
    }

    public function test_publication_and_resumption_competing_for_one_batch(): void
    {
        if (DB::connection()->getDriverName() !== 'mysql') {
            $this->markTestSkipped('Requires independent MySQL connections.');
        }
        $primary = DB::getDefaultConnection();
        $settings = config('database.connections.'.$primary);
        config(['database.connections.publisher' => $settings, 'database.connections.resumer' => $settings]);
        DB::setDefaultConnection('publisher');
        $owner = $this->account('03000000398', User::FARMER);
        Sanctum::actingAs($owner);
        $farm = Farm::forceCreate(['user_id' => $owner->id, 'name' => 'Race', 'location' => 'Test']);
        $field = $farm->fields()->create(['name' => 'North', 'location' => 'Test', 'area' => '1', 'area_unit' => 'acre']);
        $cycle = $field->cycles()->create();
        $cycle->forceFill(['crop' => 'rice'])->save();
        $batch = $this->postJson("/api/v1/farms/$farm->id/fields/$field->id/cycles/$cycle->id/harvests", $this->payload)->assertCreated()->json('data.id');
        $path = '/api/v1/marketplace/crop-listings';
        $input = ['harvest_id' => $batch, 'location' => 'Farm', 'advertised_quantity' => '1', 'quantity_unit' => 'kg', 'publish' => true];
        try {
            $paused = $this->postJson($path, $input)->assertCreated()->json('data.id');
            $this->postJson("/api/v1/marketplace/listings/$paused/pause")->assertOk();
            DB::connection('resumer')->statement('SET SESSION innodb_lock_wait_timeout = 1');
            $blocked = false;
            Listing::creating(function () use ($paused, &$blocked) {
                DB::setDefaultConnection('resumer');
                try {
                    $this->withoutExceptionHandling()->postJson("/api/v1/marketplace/listings/$paused/resume");
                } catch (QueryException $e) {
                    $this->assertSame(1205, $e->errorInfo[1]);
                    $blocked = true;
                } finally {
                    DB::setDefaultConnection('publisher');
                    $this->withExceptionHandling();
                }
            });
            $this->postJson($path, $input)->assertCreated();
            $this->assertTrue($blocked);
            DB::setDefaultConnection('resumer');
            $this->postJson("/api/v1/marketplace/listings/$paused/resume")->assertConflict();
            $this->assertSame(1, DB::table('listings')->where('harvest_id', $batch)->where('status', 'active')->count());
        } finally {
            DB::setDefaultConnection('publisher');
            DB::table('listings')->where('harvest_id', $batch)->delete();
            DB::table('harvests')->where('id', $batch)->delete();
            $cycle->delete();
            $field->delete();
            $farm->delete();
            $owner->delete();
            DB::setDefaultConnection($primary);
            DB::purge('publisher');
            DB::purge('resumer');
        }
    }

    public function test_competing_offer_and_loss_recheck_reserved_stock_on_mysql(): void
    {
        if (DB::getDriverName() !== 'mysql') {
            $this->markTestSkipped('Requires independent InnoDB connections.');
        }
        $primary = DB::getDefaultConnection();
        $cfg = config('database.connections.'.$primary);
        config(['database.connections.offer_a' => $cfg, 'database.connections.offer_b' => $cfg]);
        DB::setDefaultConnection('offer_a');
        $owner = $this->account('03000000395', User::FARMER);
        $provider = $this->account('03000000394', User::PROVIDER);
        Sanctum::actingAs($owner);
        $farm = Farm::forceCreate(['user_id' => $owner->id, 'name' => 'Race', 'location' => 'QA']);
        $field = $farm->fields()->create(['name' => 'North', 'location' => 'QA', 'area' => '2', 'area_unit' => 'acre']);
        $cycle = $field->cycles()->create();
        $cycle->forceFill(['crop' => 'wheat'])->save();
        $path = "/api/v1/farms/$farm->id/fields/$field->id/cycles/$cycle->id/harvests";
        $batch = $this->postJson($path, $this->payload)->assertCreated()->json('data.id');
        $listing = $this->postJson('/api/v1/marketplace/crop-listings', ['harvest_id' => $batch, 'location' => 'Site', 'advertised_quantity' => '80', 'quantity_unit' => 'kg', 'publish' => true])->assertCreated()->json('data.id');
        $list = "/api/v1/marketplace/listings/$listing/offers";
        $url = '/api/v1/marketplace/offers';
        Sanctum::actingAs($provider);
        $terms = ['quantity' => '65', 'unit' => 'kg', 'price_basis' => 'per_kg', 'price_pkr' => '20.50', 'valid_minutes' => 20];
        $one = $this->postJson($list, [...$terms, 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        $two = $this->postJson($list, [...$terms, 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        Sanctum::actingAs($owner);
        $loss = ['quantity' => '20', 'unit' => 'kg', 'loss_date' => '2026-12-09', 'submission_key' => 'competing-loss-0001'];
        try {
            DB::connection('offer_b')->statement('SET SESSION innodb_lock_wait_timeout=1');
            $attempted = false;
            DB::connection()->beforeExecuting(function ($sql) use (&$attempted, $url, $two, $path, $batch, $loss) {
                if ($attempted || ! str_starts_with($sql, 'update `crop_offers`')) {
                    return;
                }
                $attempted = true;
                DB::setDefaultConnection('offer_b');
                try {
                    foreach ([["$url/$two/accept", ['confirmed' => true]], ["$path/$batch/losses", $loss]] as [$target,$data]) {
                        try {
                            $this->withoutExceptionHandling()->postJson($target, $data);
                            $this->fail('Competing writer bypassed the batch lock.');
                        } catch (QueryException $failure) {
                            $this->assertSame(1205, $failure->errorInfo[1]);
                        }
                    }
                } finally {
                    $this->withExceptionHandling();
                    DB::setDefaultConnection('offer_a');
                }
            });
            $this->postJson("$url/$one/accept", ['confirmed' => true])->assertOk();
            $this->assertTrue($attempted);
            DB::setDefaultConnection('offer_b');
            $this->postJson("$url/$two/accept", ['confirmed' => true])->assertConflict();
            $this->postJson("$path/$batch/losses", $loss)->assertConflict();
            $this->getJson($path)->assertJsonPath('balance.remaining_kg', '15.001');
            $this->getJson("/api/v1/marketplace/listings/$listing")->assertJsonPath('data.status', 'partially_available');
        } finally {
            DB::setDefaultConnection('offer_a');
            DB::table('market_notifications')->whereIn('recipient_id', [$owner->id, $provider->id])->delete();
            DB::table('crop_offer_history')->whereIn('offer_id', [$one, $two])->delete();
            DB::table('crop_offers')->where('listing_id', $listing)->delete();
            DB::table('listings')->where('id', $listing)->delete();
            DB::table('harvest_losses')->where('harvest_id', $batch)->delete();
            DB::table('harvests')->where('id', $batch)->delete();
            $cycle->delete();
            $field->delete();
            $farm->delete();
            $owner->delete();
            $provider->delete();
            DB::setDefaultConnection($primary);
            DB::purge('offer_a');
            DB::purge('offer_b');
        }
    }

    public function test_precision_roles_hierarchy_and_read_only(): void
    {
        foreach (['0', '-1', '0.000001', 1.2] as $value) {
            $this->postJson($this->path, [...$this->payload, 'quantity' => $value])->assertUnprocessable()->assertJsonValidationErrors('quantity');
        }
        $this->postJson($this->path, [...$this->payload, 'unit' => 'acre'])->assertUnprocessable()->assertJsonValidationErrors('unit');
        $this->getJson(str_replace('/fields/', '/fields/99999', $this->path))->assertNotFound();
        foreach (['completed', 'archived'] as $status) {
            $this->cycle->forceFill(['status' => $status])->save();
            $this->postJson($this->path, $this->payload)->assertConflict();
            $this->getJson($this->path)->assertOk()->assertJsonPath('editable', false);
        }
        foreach ([['03000000302', User::FARMER], ['03000000303', User::PROVIDER]] as [$phone, $role]) {
            Sanctum::actingAs($this->account($phone, $role));
            $this->getJson($this->path)->assertForbidden();
            $this->postJson($this->path, $this->payload)->assertForbidden();
        }
        $this->assertDatabaseCount('harvests', 0);
    }
}
