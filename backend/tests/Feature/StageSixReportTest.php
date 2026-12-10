<?php

namespace Tests\Feature;

use App\Models\Farm;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class StageSixReportTest extends TestCase
{
    use RefreshDatabase;

    public function test_rule_a_uses_the_current_due_date_and_owner_scoped_dismissal(): void
    {
        $this->travelTo(Carbon::parse('2026-12-10 22:30:00', 'UTC'));
        $owner = User::create(['name' => 'QA', 'phone' => '03060000060', 'role' => User::FARMER, 'password' => 'fixture', 'account_status' => 'active']);
        $farm = Farm::forceCreate(['user_id' => $owner->id, 'name' => 'Review', 'location' => 'East']);
        $field = $farm->fields()->create(['name' => 'North', 'location' => 'East', 'area' => '1', 'area_unit' => 'acre']);
        $cycle = $field->cycles()->create();
        $table = DB::table('activities');
        $id = $table->insertGetId(['type' => 'irrigation', 'crop_cycle_id' => $cycle->id, 'planned_date' => '2026-12-10', 'status' => 'scheduled']);
        Sanctum::actingAs($owner);
        $read = fn ($offset) => collect($this->getJson("/api/v1/recommendations?offset_minutes=$offset")->assertOk()->json('data'))->where('rule', 'A')->values();
        $this->assertCount(0, $read(0));
        $card = $read(300)->sole();
        $this->assertSame("/activities/$id", $card['action']);
        $table->where('id', $id)->update(['planned_date' => '2026-12-12', 'status' => 'postponed']);
        $this->assertCount(0, $read(300));
        $table->where('id', $id)->update(['planned_date' => '2026-12-09']);
        $new = $read(300)->sole();
        $this->assertNotSame($card['facts_hash'], $new['facts_hash']);
        $this->postJson('/api/v1/recommendations/dismiss', ['offset_minutes' => 300, 'identity' => $card['identity'], 'facts_hash' => $card['facts_hash']])->assertConflict();
        $other = User::create(['name' => 'QA2', 'phone' => '03060000061', 'role' => User::FARMER, 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($other);
        $this->assertCount(0, $read(300));
        $this->postJson('/api/v1/recommendations/dismiss', ['offset_minutes' => 300, 'identity' => $new['identity'], 'facts_hash' => $new['facts_hash']])->assertConflict();
        Sanctum::actingAs($owner);
        foreach (['completed', 'cancelled'] as $status) {
            $table->where('id', $id)->update(['status' => $status]);
            $this->assertCount(0, $read(300));
        }
    }

    public function test_at27_comparable_harvest_facts_only_exist_after_harvesting_is_complete(): void
    {
        $f = User::create(['name' => 'Review', 'phone' => '03060000077', 'role' => User::FARMER, 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($f);
        $farm = Farm::forceCreate(['user_id' => $f->id, 'name' => 'West', 'location' => 'QA']);
        $field = $farm->fields()->create(['name' => 'Plot', 'location' => 'QA', 'area' => '1', 'area_unit' => 'acre']);
        $c = $field->cycles()->create();
        $c->forceFill(['crop' => 'Maize', 'expected_quantity' => '200', 'quantity_unit' => 'maund', 'expected_kg' => '8000.000', 'harvesting_complete' => true])->save();
        $url = "/api/v1/reports/crops/$c->id";
        $this->getJson($url)->assertOk()->assertJsonPath('data.harvest_variance', null);
        $c->forceFill(['harvesting_complete' => false])->save();
        $this->postJson("/api/v1/farms/$farm->id/fields/$field->id/cycles/$c->id/harvests", ['quantity' => '120', 'unit' => 'maund', 'harvest_date' => '2026-12-10', 'submission_key' => (string) Str::uuid()])->assertCreated();
        $this->getJson($url)->assertJsonPath('data.harvest_variance', null);
        $c->forceFill(['harvesting_complete' => true])->save();
        $this->getJson($url)->assertJsonPath('data.harvest_variance.expected_kg', '8000.000')->assertJsonPath('data.harvest_variance.actual_kg', '4800.000')
            ->assertJsonPath('data.harvest_variance.difference_kg', '-3200.000')->assertJsonPath('data.harvest_variance.difference_maund', '-80');
        $c->forceFill(['quantity_unit' => 'unknown'])->save();
        $this->getJson($url)->assertJsonPath('data.harvest_variance', null);
        $c->forceFill(['quantity_unit' => 'kg', 'expected_kg' => null])->save();
        $this->getJson($url)->assertJsonPath('data.harvest_variance', null);
    }

    public function test_example_e_reconciles_readiness_budget_stock_and_proceeds(): void
    {
        $f = User::create(['name' => 'Review', 'phone' => '03060000001', 'role' => User::FARMER, 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($f);
        $farm = Farm::forceCreate(['user_id' => $f->id, 'name' => 'East', 'location' => 'Review']);
        $field = $farm->fields()->create(['name' => 'North', 'location' => 'Review', 'area' => '1', 'area_unit' => 'acre']);
        $cycle = $field->cycles()->create();
        $cycle->forceFill(['crop' => 'Wheat', 'season' => 'Rabi', 'budget_pkr' => '200000.00', 'status' => 'harvested', 'harvesting_complete' => true])->save();
        $base = "/api/v1/farms/$farm->id/fields/$field->id/cycles/$cycle->id";
        $h = $this->postJson("$base/harvests", ['quantity' => '100', 'unit' => 'maund', 'harvest_date' => '2026-12-10', 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        foreach ([['seeds', '100000'], ['storage', '12000'], ['transport', '8000']] as [$category,$amount]) {
            $e = $this->postJson("$base/expenses", ['category' => $category, 'amount_pkr' => $amount, 'status' => 'actual', 'expense_date' => '2026-12-10', 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        }
        $this->postJson("/api/v1/sale-cycles/$cycle->id/sales", ['confirmed' => true, 'buyer' => 'Mill', 'sale_date' => '2026-12-10', 'quantity' => '80', 'unit' => 'maund', 'price_pkr' => '2250', 'price_basis' => 'per_maund', 'costs_complete' => true,
            'batches' => [['harvest_id' => $h, 'quantity' => '80', 'unit' => 'maund']], 'costs' => [['expense_id' => $e, 'amount_pkr' => '8000']]], ['Idempotency-Key' => (string) Str::uuid()])->assertCreated();
        $url = "/api/v1/reports/crops/$cycle->id";
        $data = $this->getJson($url)->assertOk()->assertJsonPath('data.revenue_pkr', '180000.00')->assertJsonPath('data.sale_net_pkr', '172000.00')
            ->assertJsonPath('data.result_pkr', '60000.00')->assertJsonPath('data.final', false)->assertJsonPath('data.unsold_kg', '800.000')
            ->assertJsonPath('data.budget.spent_pkr', '120000.00')->assertJsonPath('data.budget.remaining_pkr', '80000.00')->assertJsonPath('data.budget.utilization_pct', '60.00')->json('data');
        $this->getJson("$url/closure")->assertOk()->assertJsonPath('data.report.result_pkr', $data['result_pkr'])->assertJsonCount(0, 'data.active_listings')->assertJsonCount(0, 'data.accepted_offers');
        $this->getJson('/api/v1/reports/season?season=Rabi')->assertOk()->assertJsonPath('data.result_pkr', '60000.00')->assertJsonPath('data.budget.utilization_pct', '60.00')->assertJsonPath('data.final', false);
        $this->getJson('/api/v1/reports/season?season=Kharif')->assertNotFound();
        $second = $field->cycles()->create();
        $second->forceFill(['crop' => 'Barley', 'season' => 'Rabi', 'status' => 'completed'])->save();
        $other = $field->cycles()->create();
        $other->forceFill(['crop' => 'Cotton', 'season' => 'Kharif'])->save();
        $shared = $this->postJson("$base/expenses", ['category' => 'transport', 'amount_pkr' => '15000', 'status' => 'actual', 'is_shared' => true, 'expense_date' => '2026-12-10', 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
        $shares = ['version' => 1, 'shares' => [['cycle_id' => $cycle->id, 'amount_pkr' => '9000'], ['cycle_id' => $other->id, 'amount_pkr' => '4000']]];
        $this->putJson("$base/expenses/$shared/crop-shares", $shares)->assertOk();
        $this->getJson('/api/v1/reports/season?season=Rabi')->assertJsonPath('data.budget.spent_pkr', '129000.00')->assertJsonPath('data.budget.planned_pkr', null)->assertJsonPath('data.budget.utilization_pct', null)
            ->assertJsonPath('data.shared.0.unallocated_pkr', '2000.00')->assertJsonPath('data.result_pkr', '51000.00')->assertJsonPath('data.final', false);
        $this->getJson('/api/v1/reports/season?season=Kharif')->assertJsonPath('data.budget.spent_pkr', '4000.00')->assertJsonPath('data.sale_net_pkr', '0.00');
        $this->putJson("$base/expenses/$shared/crop-shares", ['version' => 2, 'shares' => []])->assertOk();
        $other->forceFill(['status' => 'archived'])->save();
        $cycle->forceFill(['budget_pkr' => '110000'])->save();
        $advice = '/api/v1/recommendations?offset_minutes=300';
        $item = $this->getJson($advice)->assertOk()->assertJsonPath('data.0.rule', 'B')->assertJsonPath('data.0.facts.overrun_pkr', '10000.00')->json('data.0');
        $dismiss = ['identity' => $item['identity'], 'facts_hash' => $item['facts_hash'], 'offset_minutes' => 300];
        $this->postJson('/api/v1/recommendations/dismiss', $dismiss)->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.rule', 'F');
        $this->getJson('/api/v1/dashboard/recommendations?offset_minutes=300')->assertJsonPath('data.current', 1);
        $this->postJson("$base/expenses", ['category' => 'seeds', 'amount_pkr' => '200', 'status' => 'estimated', 'expense_date' => '2026-12-10', 'submission_key' => (string) Str::uuid()])->assertCreated();
        $this->getJson($advice)->assertJsonCount(2, 'data')->assertJsonPath('data.0.rule', 'D');
        $cycle->forceFill(['budget_pkr' => '115000'])->save();
        $this->getJson($advice)->assertJsonCount(3, 'data')->assertJsonPath('data.0.facts.overrun_pkr', '5000.00');
        if (getenv('AV6_CAPTURE') === '1') {
            $paths = ['choices' => '/api/v1/reports/crops', 'report' => $url, 'closure' => "$url/closure", 'advice' => $advice, 'season' => '/api/v1/reports/season?season=Rabi'];
            $capture = ['id' => $cycle->id];
            foreach ($paths as $name => $path) {
                $capture[$name] = $this->getJson($path)->assertOk()->json('data');
            }
            file_put_contents(base_path('../docs/stage-6/verification/review-data.json'), json_encode($capture, JSON_PRETTY_PRINT | JSON_THROW_ON_ERROR));
        }
        foreach ([[User::FARMER, 404], [User::PROVIDER, 403]] as $i => [$role,$code]) {
            Sanctum::actingAs(User::create(['name' => 'Other', 'phone' => '0306000001'.$i, 'role' => $role, 'password' => 'fixture', 'account_status' => 'active']));
            $this->getJson($url)->assertStatus($code);
            $this->getJson("$url/closure")->assertStatus($code);
        }
    }
}
