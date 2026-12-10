<?php

namespace Tests\Feature;

use App\Models\Farm;
use App\Models\User;
use App\Services\OfferComparison;
use Carbon\Carbon;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class StageSixDecisionsTest extends TestCase
{
    use RefreshDatabase;

    private $owner;

    private $farm;

    private $field;

    private $c;

    private $base;

    private $url;

    private function setupCrop(string $phone): void
    {
        $this->owner = User::create(['role' => User::FARMER, 'name' => 'Test', 'phone' => $phone, 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($this->owner);
        $this->farm = Farm::forceCreate(['user_id' => $this->owner->id, 'name' => 'QA', 'location' => 'QA']);
        $this->field = $this->farm->fields()->create(['name' => 'QA', 'area' => '1', 'area_unit' => 'acre', 'location' => 'QA']);
        $this->c = $this->field->cycles()->create();
        $this->c->forceFill(['crop' => 'Rice', 'season' => 'QA', 'status' => 'harvested', 'harvesting_complete' => true])->save();
        $this->base = "/api/v1/farms/{$this->farm->id}/fields/{$this->field->id}/cycles/{$this->c->id}";
        $this->url = "/api/v1/reports/crops/{$this->c->id}";
    }

    protected function setUp(): void
    {
        parent::setUp();
        $this->setupCrop('03060000110');
    }

    private function ready()
    {
        return $this->getJson("$this->url/closure")->assertOk()->json('data');
    }

    private function checklist()
    {
        return ['sales_recorded' => true, 'expenses_recorded' => true, 'exclude_unsold' => true, 'revision' => $this->ready()['revision']];
    }

    private function expense($shared = false)
    {
        return $this->postJson("$this->base/expenses", ['category' => 'transport', 'expense_date' => '2026-12-10', 'amount_pkr' => '250.25', 'status' => 'estimated', 'is_shared' => $shared, 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data');
    }

    private function harvest()
    {
        return $this->postJson("$this->base/harvests", ['quantity' => '120', 'unit' => 'maund', 'harvest_date' => '2026-12-10', 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
    }

    public function test_report_counts_one_shared_transport_charge_and_no_revenue_for_unsold_stocks(): void
    {
        $batch = $this->harvest();
        $expense = $this->postJson("$this->base/expenses", ['category' => 'transport', 'expense_date' => '2026-12-10', 'status' => 'actual', 'amount_pkr' => '15000.00', 'is_shared' => true, 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        $this->putJson("$this->base/expenses/$expense/crop-shares", ['version' => 1, 'shares' => [['cycle_id' => $this->c->id, 'amount_pkr' => '15000.00']]])->assertOk();
        foreach (['9000.00', '6000.00'] as $i => $cost) {
            $this->postJson("/api/v1/sale-cycles/{$this->c->id}/sales", ['buyer' => 'Mill '.$i, 'sale_date' => '2026-12-10', 'confirmed' => true, 'quantity' => '10', 'unit' => 'maund', 'price_pkr' => '3000', 'price_basis' => 'per_maund', 'costs_complete' => true,
                'batches' => [['harvest_id' => $batch, 'quantity' => '10', 'unit' => 'maund']], 'costs' => [['expense_id' => $expense, 'amount_pkr' => $cost]]], ['Idempotency-Key' => (string) Str::uuid()])->assertCreated();
        }
        $this->getJson($this->url)->assertJsonPath('data.budget.spent_pkr', '15000.00')->assertJsonPath('data.sale_net_pkr', '45000.00')->assertJsonPath('data.result_pkr', '45000.00')->assertJsonPath('data.unsold_kg', '4000.000');
        $this->postJson("$this->url/close", $this->checklist())->assertOk()->assertJsonPath('data.report.final', true);
        $this->postJson("$this->base/harvests/$batch/losses", ['quantity' => '1', 'unit' => 'kg', 'loss_date' => '2026-12-10', 'submission_key' => (string) Str::uuid()])->assertConflict();
        $this->putJson("$this->base/expenses/$expense/crop-shares", ['version' => 4, 'shares' => []])->assertConflict();
        $this->c->refresh()->forceFill(['status' => 'archived'])->save();
        $this->postJson("$this->url/reopen", ['confirmed' => true, 'reason' => 'Review', 'revision' => $this->ready()['revision']])->assertConflict();
    }

    public function test_checklist_uses_current_facts_and_reopening_requires_new_confirmations(): void
    {
        $old = $this->checklist();
        $h = $this->harvest();
        $this->postJson("$this->url/close", $old)->assertConflict();
        $this->c->forceFill(['harvesting_complete' => false])->save();
        $this->postJson("$this->url/close", $this->checklist())->assertConflict();
        $this->c->forceFill(['harvesting_complete' => true])->save();
        $listing = $this->postJson('/api/v1/marketplace/crop-listings', ['harvest_id' => $h, 'location' => 'QA', 'advertised_quantity' => '1', 'quantity_unit' => 'kg', 'publish' => true])->assertCreated()->json('data.id');
        $this->postJson("$this->url/close", $this->checklist())->assertConflict();
        $this->postJson("/api/v1/marketplace/listings/$listing/pause")->assertOk();
        $offer = DB::table('crop_offers')->insertGetId(['listing_id' => $listing, 'source' => 'in_app', 'status' => 'accepted', 'quantity' => '1', 'unit' => 'kg', 'quantity_kg' => '1', 'price_pkr' => '1', 'price_basis' => 'per_kg', 'expires_at' => now()->addHour()]);
        $this->postJson("$this->url/close", $this->checklist())->assertConflict();
        DB::table('crop_offers')->where('id', $offer)->update(['status' => 'cancelled']);
        $v = $this->checklist();
        foreach (['sales_recorded', 'expenses_recorded', 'exclude_unsold'] as $k) {
            $this->postJson("$this->url/close", [...$v, $k => false])->assertUnprocessable()->assertJsonValidationErrors($k);
        }
        $closed = $this->postJson("$this->url/close", $v)->assertOk()->assertJsonPath('data.report.final', true)->assertJsonPath('data.report.unsold_kg', '4800.000')->json('data.revision');
        $this->postJson("/api/v1/marketplace/listings/$listing/resume")->assertConflict();
        $this->postJson("$this->url/reopen", ['revision' => $closed, 'confirmed' => true, 'reason' => ' '])->assertUnprocessable();
        $reopen = ['confirmed' => true, 'reason' => 'Correct weigh ticket', 'revision' => $closed];
        foreach ([$this->field, $this->farm] as $parent) {
            $parent->forceFill(['archived_at' => now()])->save();
            $this->postJson("$this->url/reopen", $reopen)->assertConflict();
            $parent->forceFill(['archived_at' => null])->save();
        }
        $this->postJson("$this->url/reopen", $reopen)->assertOk()->assertJsonPath('data.report.status', 'harvested')->assertJsonPath('data.report.final', false)->assertJsonPath('data.report.harvesting_complete', true);
        $this->postJson("$this->url/close", $v)->assertConflict();
        $this->postJson("$this->url/close", $this->checklist())->assertOk();
        $this->assertDatabaseHas('listings', ['id' => $listing, 'status' => 'paused']);
        $this->assertDatabaseHas('crop_offers', ['id' => $offer, 'status' => 'cancelled']);
        $this->assertDatabaseCount('crop_decisions', 3);
    }

    public function test_estimate_resolution_audits_original_shares_and_checks_every_parent(): void
    {
        $peer = $this->field->cycles()->create();
        $shared = $this->expense(true);
        $this->assertTrue($this->ready()['can_close']);
        $this->putJson("$this->base/expenses/{$shared['id']}/crop-shares", ['version' => 1, 'shares' => [['cycle_id' => $peer->id, 'amount_pkr' => '40.25'], ['cycle_id' => $this->c->id, 'amount_pkr' => '150']]])->assertOk();
        $this->postJson("$this->url/close", $this->checklist())->assertConflict();
        $end = "/api/v1/reports/estimates/{$shared['id']}/not-incurred";
        $v = ['version' => 2, 'confirmed' => true, 'reason' => 'Delivery cancelled'];
        $this->postJson($end, [...$v, 'confirmed' => false])->assertUnprocessable();
        $this->postJson($end, [...$v, 'reason' => ''])->assertUnprocessable();
        $peer->forceFill(['status' => 'completed'])->save();
        $this->postJson($end, $v)->assertConflict();
        $peer->forceFill(['status' => 'planned'])->save();
        $other = User::create(['role' => User::FARMER, 'name' => 'Other', 'phone' => '03060000111', 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($other);
        $this->postJson($end, $v)->assertNotFound();
        $this->postJson("$this->url/close", [])->assertNotFound();
        Sanctum::actingAs($this->owner);
        $this->postJson($end, $v)->assertOk()->assertJsonPath('data.amount_pkr', '250.25')->assertJsonPath('data.status', 'not_incurred');
        $this->assertDatabaseCount('expense_crop_shares', 2);
        $audit = DB::table('crop_decisions')->sole();
        $this->assertSame('Delivery cancelled', $audit->reason);
        $this->assertSame($this->owner->id, $audit->actor_id);
        $this->assertCount(2, json_decode($audit->context, true)['before']['shares']);
        $this->assertSame('transport', json_decode($audit->context, true)['before']['record']['category']);
        $this->getJson("/api/v1/sale-cycles/{$this->c->id}/options")->assertOk()->assertJsonCount(0, 'data.costs');
        $this->getJson("/api/v1/sale-cycles/{$this->c->id}/expenses/{$shared['id']}/sale-allocations")->assertUnprocessable();
        $this->postJson($end, $v)->assertConflict();
        $this->getJson("$this->url/closure")->assertJsonCount(0, 'data.report.estimates')->assertJsonPath('data.report.budget.spent_pkr', '0.00')->assertJsonPath('data.can_close', true);
    }

    public function test_live_sale_completeness_and_missing_costs_are_independent_blockers(): void
    {
        $h = $this->harvest();
        $sale = $this->postJson("/api/v1/sale-cycles/{$this->c->id}/sales", ['buyer' => 'Mill', 'sale_date' => '2026-12-10', 'confirmed' => true, 'quantity' => '1', 'unit' => 'kg', 'price_pkr' => '100.00', 'price_basis' => 'per_kg', 'costs_complete' => false, 'batches' => [['harvest_id' => $h, 'quantity' => '1', 'unit' => 'kg']], 'costs' => []], ['Idempotency-Key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        $this->postJson("$this->url/close", $this->checklist())->assertConflict();
        $this->postJson("/api/v1/sales/$sale/confirm-costs", ['confirmed' => true, 'version' => 1])->assertOk();
        DB::table('sales')->where('id', $sale)->update(['missing_costs' => 'Labour invoice pending']);
        $this->postJson("$this->url/close", $this->checklist())->assertConflict();
        DB::table('sales')->where('id', $sale)->update(['missing_costs' => null]);
        $this->postJson("$this->url/close", $this->checklist())->assertOk()->assertJsonPath('data.report.result_pkr', '100.00');
    }

    public function test_recommendations_c_e_f_boundaries_and_material_facts(): void
    {
        $this->travelTo(Carbon::parse('2026-12-10 22:30:00', 'UTC')); // Already 11 December in PKT.
        $this->c->forceFill(['status' => 'growing', 'harvesting_complete' => false, 'expected_harvest_date' => '2026-12-18', 'quantity_unit' => 'maund', 'expected_quantity' => '200', 'expected_kg' => '8000.000'])->save();
        $activities = DB::table('activities');
        $task = $activities->insertGetId(['crop_cycle_id' => $this->c->id, 'type' => 'irrigation', 'planned_date' => '2026-12-18', 'status' => 'postponed']);
        $activities->insert(['crop_cycle_id' => $this->c->id, 'type' => 'planting', 'planned_date' => '2026-12-19', 'status' => 'scheduled']);
        $cards = fn ($rule) => collect($this->getJson('/api/v1/recommendations?offset_minutes=300')->assertOk()->json('data'))->where('rule', $rule)->values();
        $item = $cards('C')->sole();
        $this->assertCount(1, $item['facts']['activities']);
        foreach (['2026-12-19', null, '2026-12-10'] as $date) {
            $this->c->forceFill(['expected_harvest_date' => $date])->save();
            $this->assertCount(0, $cards('C'));
        }
        $activities->where('id', $task)->update(['planned_date' => '2026-12-11']);
        $this->c->forceFill(['expected_harvest_date' => '2026-12-11'])->save();
        $this->assertCount(1, $cards('C'));
        $h = $this->harvest();
        $this->assertCount(0, $cards('F'));
        $this->c->forceFill(['harvesting_complete' => true])->save();
        $this->assertCount(0, $cards('C'));
        $f = $cards('F')->sole();
        $this->assertSame('3200.000', $f['facts']['absolute']);
        $this->assertSame('40.00', $f['facts']['percentage']);
        $this->assertSame('below', $f['facts']['direction']);
        $this->c->forceFill(['expected_kg' => '0.000'])->save();
        $this->assertNull($cards('F')->sole()['facts']['percentage']);
        $this->c->forceFill(['expected_kg' => '4800.000'])->save();
        $this->assertCount(0, $cards('F'));
        $list = $this->postJson('/api/v1/marketplace/crop-listings', ['harvest_id' => $h, 'quantity_unit' => 'kg', 'advertised_quantity' => '20', 'location' => 'QA', 'publish' => true])->assertCreated()->json('data.id');
        $terms = ['listing_id' => $list, 'quantity' => '1', 'unit' => 'kg', 'quantity_kg' => '1', 'price_pkr' => '20', 'price_basis' => 'per_kg', 'status' => 'proposed', 'expires_at' => now()->addHour()];
        $offers = DB::table('crop_offers');
        $one = $offers->insertGetId($terms + ['source' => 'manual', 'estimated_costs' => '{}']);
        $this->assertCount(0, $cards('E'));
        $two = $offers->insertGetId($terms + ['source' => 'in_app', 'estimated_costs' => json_encode(array_fill_keys(OfferComparison::COSTS, '0'))]);
        $e = $cards('E')->sole();
        $this->assertSame([$one], $e['facts']['unranked']);
        $this->assertSame([$two], $e['facts']['ranked']);
        $this->postJson('/api/v1/recommendations/dismiss', ['identity' => $e['identity'], 'facts_hash' => $e['facts_hash'], 'offset_minutes' => 300])->assertOk();
        DB::table('listings')->where('id', $list)->update(['description' => 'Cosmetic edit']);
        $this->owner->forceFill(['preferred_language' => 'ur'])->save();
        $this->assertCount(0, $cards('E'));
        $offers->where('id', $two)->update(['price_pkr' => '21.00']);
        $this->assertCount(1, $cards('E'));
        foreach (['withdrawn', 'declined', 'cancelled', 'accepted'] as $status) {
            $offers->where('id', $two)->update(['status' => $status]);
            $this->assertCount(0, $cards('E'));
        }
        $offers->where('id', $two)->update(['status' => 'proposed', 'expires_at' => now()]);
        $this->assertCount(0, $cards('E'));
    }

    public function test_shared_estimate_resolution_blocks_competing_confirmation_and_rolls_back_on_audit_failure(): void
    {
        $primary = DB::getDefaultConnection();
        if (DB::getDriverName() !== 'mysql') {
            $this->markTestSkipped('InnoDB required');
        }
        $cfg = config('database.connections.'.$primary);
        config(['database.connections.resolver' => $cfg, 'database.connections.confirmer' => $cfg]);
        DB::setDefaultConnection('resolver');
        $this->setupCrop('03060000113');
        $e = $this->expense(true);
        $shares = "$this->base/expenses/{$e['id']}/crop-shares";
        $end = "/api/v1/reports/estimates/{$e['id']}/not-incurred";
        $confirm = "$this->base/expenses/{$e['id']}/confirm-actual";
        $resolution = ['version' => 2, 'confirmed' => true, 'reason' => 'Work cancelled'];
        $blocked = false;
        $fail = true;
        try {
            $this->putJson($shares, ['version' => 1, 'shares' => [['cycle_id' => $this->c->id, 'amount_pkr' => '199.95']]])->assertOk();
            DB::connection('confirmer')->statement('SET SESSION innodb_lock_wait_timeout=1');
            DB::connection()->beforeExecuting(function ($sql) use (&$fail, &$blocked, $confirm) {
                if (! str_starts_with($sql, 'insert into `crop_decisions`') || ! $fail) {
                    return;
                }
                $fail = false;
                DB::setDefaultConnection('confirmer');
                try {
                    $this->withoutExceptionHandling()->postJson($confirm, ['version' => 2]);
                    $this->fail('Confirmation bypassed estimate lock');
                } catch (QueryException $exception) {
                    $this->assertSame(1205, $exception->errorInfo[1]);
                    $blocked = true;
                } finally {
                    $this->withExceptionHandling();
                    DB::setDefaultConnection('resolver');
                }
                throw new \RuntimeException('Simulated audit failure');
            });
            $this->postJson($end, $resolution)->assertInternalServerError();
            $this->assertTrue($blocked);
            $this->assertDatabaseHas('expenses', ['id' => $e['id'], 'status' => 'estimated', 'version' => 2]);
            $this->assertDatabaseHas('expense_crop_shares', ['expense_id' => $e['id'], 'amount_pkr' => '199.95']);
            $this->postJson($end, $resolution)->assertOk();
            DB::setDefaultConnection('confirmer');
            $this->postJson($confirm, ['version' => 2])->assertConflict();
            $this->assertSame(1, DB::table('crop_decisions')->where('crop_cycle_id', $this->c->id)->count());
        } finally {
            DB::setDefaultConnection('resolver');
            DB::table('crop_decisions')->where('crop_cycle_id', $this->c->id)->delete();
            DB::table('record_corrections')->where('actor_id', $this->owner->id)->delete();
            DB::table('expense_crop_shares')->where('expense_id', $e['id'])->delete();
            DB::table('expenses')->where('id', $e['id'])->delete();
            $this->c->delete();
            $this->field->delete();
            $this->farm->delete();
            $this->owner->delete();
            DB::setDefaultConnection($primary);
            DB::purge('resolver');
            DB::purge('confirmer');
        }
    }

    public function test_closure_blocks_a_competing_mysql_expense_then_rejects_it_after_commit(): void
    {
        $primary = DB::getDefaultConnection();
        if (DB::getDriverName() !== 'mysql') {
            $this->markTestSkipped('InnoDB required');
        }
        $cfg = config('database.connections.'.$primary);
        config(['database.connections.closer' => $cfg, 'database.connections.writer' => $cfg]);
        DB::setDefaultConnection('closer');
        $this->setupCrop('03060000112');
        $seen = false;
        $expense = ['category' => 'seeds', 'expense_date' => '2026-12-10', 'status' => 'estimated', 'amount_pkr' => '15.50', 'submission_key' => (string) Str::uuid()];
        try {
            DB::connection('writer')->statement('SET SESSION innodb_lock_wait_timeout=1');
            DB::connection()->beforeExecuting(function ($sql) use (&$seen, $expense) {
                if ($seen || ! str_starts_with($sql, 'update `crop_cycles`')) {
                    return;
                }$seen = true;
                DB::setDefaultConnection('writer');
                try {
                    $this->withoutExceptionHandling()->postJson("$this->base/expenses", $expense);
                    $this->fail('Competing write bypassed owner lock');
                } catch (QueryException $e) {
                    $this->assertSame(1205, $e->errorInfo[1]);
                } finally {
                    $this->withExceptionHandling();
                    DB::setDefaultConnection('closer');
                }
            });
            $this->postJson("$this->url/close", $this->checklist())->assertOk();
            $this->assertTrue($seen);
            DB::setDefaultConnection('writer');
            $this->postJson("$this->base/expenses", $expense)->assertConflict();
        } finally {
            DB::setDefaultConnection('closer');
            DB::table('crop_decisions')->where('crop_cycle_id', $this->c->id)->delete();
            DB::table('expenses')->where('crop_cycle_id', $this->c->id)->delete();
            $this->c->delete();
            $this->field->delete();
            $this->farm->delete();
            $this->owner->delete();
            DB::setDefaultConnection($primary);
            DB::purge('closer');
            DB::purge('writer');
        }
    }
}
