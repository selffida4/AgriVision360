<?php

namespace Tests\Feature;

use App\Models\Farm;
use App\Models\Harvest;
use App\Models\User;
use App\Services\CropBudget;
use App\Services\HarvestStock;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class StageFiveSaleTest extends TestCase
{
    use RefreshDatabase;

    private $user;

    private $cycle;

    private $a;

    private $b;

    private $offer;

    private $expense;

    private $url;

    protected function setUp(): void
    {
        parent::setUp();
        $this->user = User::create(['name' => 'QA', 'role' => User::FARMER, 'phone' => '03050000001', 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($this->user);
        $farm = Farm::forceCreate(['user_id' => $this->user->id, 'name' => 'Review', 'location' => 'QA']);
        $field = $farm->fields()->create(['name' => 'North', 'location' => 'QA', 'area' => '2', 'area_unit' => 'acre']);
        $this->cycle = $field->cycles()->create();
        $this->cycle->forceFill(['crop' => 'Wheat', 'budget_pkr' => '100000'])->save();
        $base = "/api/v1/farms/$farm->id/fields/$field->id/cycles/".$this->cycle->id;
        $batch = fn ($q) => $this->postJson("$base/harvests", ['quantity' => $q, 'unit' => 'maund', 'harvest_date' => '2026-12-10', 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        $this->a = $batch('100');
        $this->b = $batch('50');
        $this->postJson("$base/harvests/".$this->a.'/losses', ['quantity' => '5', 'unit' => 'maund', 'loss_date' => '2026-12-10', 'submission_key' => (string) Str::uuid()])->assertCreated();
        $list = $this->postJson('/api/v1/marketplace/crop-listings', ['harvest_id' => $this->a, 'quantity_unit' => 'maund', 'advertised_quantity' => '95', 'location' => 'QA', 'publish' => true])->assertCreated()->json('data.id');
        $provider = User::create(['name' => 'SP', 'role' => User::PROVIDER, 'phone' => '03050000002', 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($provider);
        $this->offer = $this->postJson("/api/v1/marketplace/listings/$list/offers", ['quantity' => '60', 'unit' => 'maund', 'price_pkr' => '3000', 'price_basis' => 'per_maund', 'valid_minutes' => 60, 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        Sanctum::actingAs($this->user);
        $this->postJson('/api/v1/marketplace/offers/'.$this->offer.'/accept', ['confirmed' => true])->assertOk();
        $this->expense = $this->postJson("$base/expenses", ['category' => 'transport', 'expense_date' => '2026-12-10', 'amount_pkr' => '15000', 'status' => 'actual', 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        $this->url = '/api/v1/sale-cycles/'.$this->cycle->id.'/sales';
    }

    private function draft(): array
    {
        return ['buyer' => 'Mill', 'sale_date' => '2026-12-10', 'confirmed' => true, 'quantity' => '40', 'unit' => 'maund', 'price_pkr' => '3000', 'price_basis' => 'per_maund',
            'offer_id' => $this->offer, 'costs_complete' => false, 'batches' => [['harvest_id' => $this->a, 'quantity' => '25', 'unit' => 'maund'], ['harvest_id' => $this->b, 'quantity' => '15', 'unit' => 'maund']],
            'costs' => [['expense_id' => $this->expense, 'amount_pkr' => '9000']]];
    }

    public function test_receipt_and_offer_effects_roll_back_if_completion_notification_cannot_be_written(): void
    {
        $key = ['Idempotency-Key' => (string) Str::uuid()];
        $fail = true;
        DB::connection()->beforeExecuting(function ($sql) use (&$fail) {
            if ($fail && str_starts_with($sql, 'insert into `market_notifications`')) {
                $fail = false;
                throw new \RuntimeException('Simulated Stage 5 persistence failure');
            }
        });
        $this->postJson($this->url, $this->draft(), $key)->assertInternalServerError();
        foreach (['sales', 'sale_expense_allocations', 'sale_harvest_allocations'] as $table) {
            $this->assertDatabaseCount($table, 0);
        }
        $this->assertDatabaseHas('crop_offers', ['id' => $this->offer, 'status' => 'accepted']);
        $this->assertSame('2400.000', app(HarvestStock::class)->cycle($this->cycle->id)['reserved_kg']);
        $this->postJson($this->url, $this->draft(), $key)->assertCreated();
    }

    public function test_preview_has_no_writes_and_unknown_costs_need_no_fake_actual_expense(): void
    {
        $r = $this->draft();
        $url = '/api/v1/sale-cycles/'.$this->cycle->id.'/preview';
        $this->postJson($url, $r)->assertOk()->assertJsonPath('data.gross_pkr', '120000.00')->assertJsonPath('data.allocated_kg', '1600.000')->assertJsonPath('data.sold_kg', '1600.000');
        $this->assertDatabaseCount('sales', 0);
        $this->postJson($this->url, [...$r, 'costs' => []], ['Idempotency-Key' => (string) Str::uuid()])->assertCreated()
            ->assertJsonPath('data.net_pkr', '120000.00')->assertJsonPath('data.costs_complete', false);
        $this->assertDatabaseCount('expenses', 1);
    }

    public function test_partial_fulfilment_produces_one_receipt_and_releases_the_reservation(): void
    {
        $key = ['Idempotency-Key' => (string) Str::uuid()];
        $draft = $this->draft();
        $this->postJson($this->url, [...$draft, 'quantity' => '61'], $key)->assertUnprocessable()->assertJsonValidationErrors('quantity');
        $this->postJson($this->url, [...$draft, 'quantity' => '39'], $key)->assertUnprocessable()->assertJsonValidationErrors('batches');
        $sale = $this->postJson($this->url, $draft, $key)->assertCreated()->assertJsonPath('data.gross_pkr', '120000.00')->assertJsonPath('data.net_pkr', '111000.00')->assertJsonPath('data.costs_complete', false)->json('data');
        $this->postJson($this->url, $draft, $key)->assertOk()->assertExactJson(['data' => $sale]);
        $this->postJson($this->url, [...$draft, 'buyer' => 'Changed'], $key)->assertConflict();
        $this->postJson($this->url, $draft, ['Idempotency-Key' => (string) Str::uuid()])->assertConflict();
        $stock = app(HarvestStock::class);
        $this->assertSame('70', $stock->batch(Harvest::findOrFail($this->a))['remaining_maund']);
        $this->assertSame('35', $stock->batch(Harvest::findOrFail($this->b))['remaining_maund']);
        $this->assertSame('0.000', $stock->cycle($this->cycle->id)['reserved_kg']);
        $this->assertDatabaseHas('crop_offers', ['id' => $this->offer, 'status' => 'completed']);
        $this->assertSame(2, DB::table('market_notifications')->where('event', 'offer_completed')->count());
        $this->assertDatabaseCount('sales', 1);
    }

    public function test_competing_sale_and_loss_wait_then_recheck_committed_sold_quantity(): void
    {
        $primary = DB::getDefaultConnection();
        if (DB::getDriverName() !== 'mysql') {
            $this->markTestSkipped('Requires two MySQL connections.');
        }
        $cfg = config('database.connections.'.$primary);
        config(['database.connections.sale_writer' => $cfg, 'database.connections.sale_contender' => $cfg]);
        DB::setDefaultConnection('sale_writer');
        $actor = User::create(['name' => 'Race', 'phone' => '03050000009', 'role' => User::FARMER, 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($actor);
        $farm = Farm::forceCreate(['user_id' => $actor->id, 'name' => 'Race', 'location' => 'QA']);
        $field = $farm->fields()->create(['name' => 'North', 'location' => 'QA', 'area' => '1', 'area_unit' => 'acre']);
        $cycle = $field->cycles()->create();
        $h = "/api/v1/farms/$farm->id/fields/$field->id/cycles/$cycle->id/harvests";
        $batch = $this->postJson($h, ['quantity' => '10', 'unit' => 'kg', 'harvest_date' => '2026-12-10', 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        $path = "/api/v1/sale-cycles/$cycle->id/sales";
        $sale = [...$this->draft(), 'offer_id' => null, 'costs' => [], 'quantity' => '8', 'unit' => 'kg', 'batches' => [['harvest_id' => $batch, 'quantity' => '8', 'unit' => 'kg']]];
        $loss = ['quantity' => '8', 'unit' => 'kg', 'loss_date' => '2026-12-10', 'submission_key' => (string) Str::uuid()];
        $attempted = false;
        try {
            DB::connection('sale_contender')->statement('SET SESSION innodb_lock_wait_timeout=1');
            DB::connection()->beforeExecuting(function ($sql) use (&$attempted, $path, $sale, $h, $batch, $loss) {
                if ($attempted || ! str_starts_with($sql, 'insert into `sales`')) {
                    return;
                }
                $attempted = true;
                DB::setDefaultConnection('sale_contender');
                try {
                    foreach ([[$path, $sale, ['Idempotency-Key' => (string) Str::uuid()]], ["$h/$batch/losses", $loss, []]] as [$route,$body,$headers]) {
                        try {
                            $this->withoutExceptionHandling()->postJson($route, $body, $headers);
                            $this->fail('Competing write bypassed lock');
                        } catch (QueryException $failure) {
                            $this->assertSame(1205, $failure->errorInfo[1]);
                        }
                    }
                } finally {
                    $this->withExceptionHandling();
                    DB::setDefaultConnection('sale_writer');
                }
            });
            $this->postJson($path, $sale, ['Idempotency-Key' => (string) Str::uuid()])->assertCreated();
            $this->assertTrue($attempted);
            DB::setDefaultConnection('sale_contender');
            $this->postJson($path, $sale, ['Idempotency-Key' => (string) Str::uuid()])->assertUnprocessable()->assertJsonValidationErrors('batches.0.quantity');
            $this->postJson("$h/$batch/losses", $loss)->assertConflict();
            $this->getJson($h)->assertJsonPath('balance.remaining_kg', '2.000');
        } finally {
            DB::setDefaultConnection('sale_writer');
            DB::table('sale_harvest_allocations')->where('harvest_id', $batch)->delete();
            DB::table('sales')->where('crop_cycle_id', $cycle->id)->delete();
            DB::table('harvest_losses')->where('harvest_id', $batch)->delete();
            DB::table('harvests')->where('id', $batch)->delete();
            $cycle->delete();
            $field->delete();
            $farm->delete();
            $actor->delete();
            DB::setDefaultConnection($primary);
            DB::purge('sale_writer');
            DB::purge('sale_contender');
        }
    }

    public function test_sale_costs_within_shared_crop_caps_and_dashboard_privacy(): void
    {
        $first = $this->cycle;
        $second = $first->field->cycles()->create();
        DB::table('expenses')->where('id', $this->expense)->update(['is_shared' => true]);
        DB::table('expense_crop_shares')->insert([
            ['expense_id' => $this->expense, 'crop_cycle_id' => $first->id, 'amount_pkr' => '9000.00'],
            ['expense_id' => $this->expense, 'crop_cycle_id' => $second->id, 'amount_pkr' => '4000.00'],
        ]);
        $s = $this->postJson($this->url, $this->draft(), ['Idempotency-Key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        $path = "/api/v1/sale-cycles/$first->id/expenses/$this->expense/sale-allocations";
        $state = $this->getJson($path)->assertJsonPath('data.crop_cap_pkr', '9000.00')->assertJsonPath('data.unallocated_crop_pkr', '2000.00')->json('data');
        $this->putJson($path, ['version' => $state['version'], 'rows' => [['sale_id' => $s, 'amount_pkr' => '9000.01']]])->assertUnprocessable()->assertJsonValidationErrors('rows.0.amount_pkr');
        $this->putJson($path, ['version' => $state['version'], 'rows' => [['sale_id' => $s, 'amount_pkr' => '8200.25']]])->assertOk()->assertJsonPath('data.available_pkr', '799.75');
        $this->getJson("/api/v1/sales/$s")->assertJsonPath('data.net_pkr', '111799.75');
        $root = '/api/v1/farms/'.$first->field->farm_id.'/fields/'.$first->field_id.'/cycles/'.$first->id.'/expenses/'.$this->expense;
        $version = DB::table('expenses')->where('id', $this->expense)->value('version');
        $this->putJson($root.'/crop-shares', ['version' => $version, 'shares' => [['cycle_id' => $first->id, 'amount_pkr' => '8100.00'], ['cycle_id' => $second->id, 'amount_pkr' => '4000.00']]])->assertConflict();
        $this->putJson($root, ['version' => $version, 'amount_pkr' => '15000', 'expense_date' => '2026-12-10', 'category' => 'transport', 'phase' => 'cultivation', 'status' => 'actual'])->assertConflict();
        $this->getJson('/api/v1/dashboard/budget')->assertOk()->assertJsonPath('data.actual_pkr', '13000.00')->assertJsonPath('data.missing_plans', 1);
        $this->getJson('/api/v1/dashboard/stock')->assertOk()->assertJsonPath('data.sold_kg', '1600.000');
        $this->getJson('/api/v1/dashboard/notifications')->assertOk()->assertJsonPath('data.unread', 2);
        $this->getJson('/api/v1/dashboard/activities?offset_minutes=300')->assertOk()->assertJsonPath('data.due', 0);
        $this->getJson('/api/v1/dashboard/fields')->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/dashboard/cycles')->assertJsonCount(2, 'data');
        Sanctum::actingAs(User::where('role', User::PROVIDER)->firstOrFail());
        $this->getJson('/api/v1/dashboard/budget')->assertForbidden();
        $this->getJson('/api/v1/dashboard/cycles')->assertForbidden();
        $this->getJson('/api/v1/dashboard/offers')->assertOk()->assertJsonPath('data.statuses.completed', 1);
        $this->getJson('/api/v1/dashboard/listings')->assertOk();
        $this->getJson('/api/v1/dashboard/discovery')->assertOk()->assertJsonPath('data.eligible', 1);
    }

    public function test_cost_rejection_rolls_back_stock_and_allocations_and_separate_caps_hold(): void
    {
        $draft = $this->draft();
        $key = ['Idempotency-Key' => (string) Str::uuid()];
        $bad = [...$draft, 'costs' => [['expense_id' => $this->expense, 'amount_pkr' => '15000.01']]];
        $this->postJson($this->url, $bad, $key)->assertUnprocessable();
        $this->assertDatabaseCount('sales', 0);
        $this->assertDatabaseCount('sale_harvest_allocations', 0);
        $s1 = $this->postJson($this->url, $draft, $key)->assertCreated()->json('data.id');
        $s2 = $this->postJson($this->url, [...$draft, 'offer_id' => null, 'costs' => [['expense_id' => $this->expense, 'amount_pkr' => '6000']]], ['Idempotency-Key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        $url = '/api/v1/sale-cycles/'.$this->cycle->id.'/expenses/'.$this->expense.'/sale-allocations';
        $state = $this->getJson($url)->assertOk()->assertJsonPath('data.available_pkr', '0.00')->json('data');
        $this->putJson($url, ['version' => $state['version'], 'rows' => [['sale_id' => $s1, 'amount_pkr' => '9000'], ['sale_id' => $s2, 'amount_pkr' => '6000.01']]])->assertUnprocessable();
        $this->getJson("/api/v1/sales/$s2")->assertJsonPath('data.allocated_pkr', '6000.00');
        $this->assertSame('15000.00', app(CropBudget::class)->summary($this->cycle)['spent_pkr']);
        DB::table('expenses')->where('id', $this->expense)->update(['status' => 'estimated']);
        $this->postJson($this->url, [...$draft, 'offer_id' => null], ['Idempotency-Key' => (string) Str::uuid()])->assertUnprocessable();
        Sanctum::actingAs(User::where('role', User::PROVIDER)->firstOrFail());
        $this->getJson($url)->assertForbidden();
        $this->postJson($this->url, $draft, $key)->assertForbidden();
    }

    public function test_stage_five_review_journey_returns_consistent_screen_data(): void
    {
        $cycle = $this->cycle->id;
        $listing = DB::table('crop_offers')->where('id', $this->offer)->value('listing_id');
        $base = '/api/v1';
        $path = "/sale-cycles/$cycle";
        $f = [];
        $p = [];
        $take = function (array &$map, string $url) use ($base) {
            $map[explode('?', $url)[0]] = $this->getJson($base.$url)->assertOk()->json();
        };
        foreach ([['12.5', '2180.10', '45.25'], ['15', '1850.20', '175.00'], ['20', '1975.90', null]] as [$qty,$price,$transport]) {
            $this->postJson("$base/marketplace/listings/$listing/offers", ['quantity' => $qty, 'unit' => 'maund', 'price_pkr' => $price, 'price_basis' => 'per_maund', 'estimated_costs' => ['transport' => $transport, 'commission' => '0.00', 'packaging' => '0.00', 'loading_unloading' => '0.00', 'other' => '0.00'], 'submission_key' => (string) Str::uuid()])->assertCreated();
        }
        $take($f, "/marketplace/listings/$listing/comparison");
        $take($f, "$path/options");
        $take($f, "$path/sales");
        $draft = [...$this->draft(), 'buyer' => 'Canal grain shop', 'quantity' => '11.75', 'price_pkr' => '2265.80', 'batches' => [['harvest_id' => $this->a, 'quantity' => '7.25', 'unit' => 'maund'], ['harvest_id' => $this->b, 'quantity' => '4.5', 'unit' => 'maund']], 'costs' => [['expense_id' => $this->expense, 'amount_pkr' => '1525.90']]];
        $sale = $this->postJson($this->url, $draft, ['Idempotency-Key' => (string) Str::uuid()])->assertCreated()->assertJsonPath('data.net_pkr', '25097.25')->json('data.id');
        $take($f, "/sales/$sale");
        $take($f, "$path/expenses/$this->expense/sale-allocations");
        foreach (['budget', 'stock', 'offers', 'activities?offset_minutes=300', 'notifications', 'enquiries'] as $section) {
            $take($f, "/dashboard/$section");
        }
        Sanctum::actingAs(User::where('role',User::PROVIDER)->firstOrFail());
        foreach (['listings', 'discovery', 'offers', 'notifications'] as $section) {
            $take($p,"/dashboard/$section");
        }
        if (getenv('AV5_CAPTURE') === '1') {
            $file = base_path('../docs/stage-5/verification/review-data.json');
            file_put_contents($file,json_encode(['cycle' => $cycle, 'expense' => $this->expense, 'listing' => $listing, 'sale' => $sale, 'farmer' => $f, 'provider' => $p],JSON_PRETTY_PRINT | JSON_THROW_ON_ERROR));
        }
    }
}
