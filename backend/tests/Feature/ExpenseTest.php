<?php

namespace Tests\Feature;

use App\Models\Expense;
use App\Models\Farm;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ExpenseTest extends TestCase
{
    use RefreshDatabase;

    protected string $url;

    protected array $draft = ['amount_pkr' => '100000', 'category' => 'seeds', 'expense_date' => '2026-12-08', 'status' => 'actual', 'description' => 'Test'];

    protected $owner;

    protected $farm;

    protected $field;

    protected $cycle;

    protected function setUp(): void
    {
        parent::setUp();
        $this->owner = User::create(['name' => 'QA', 'phone' => '03000000401', 'role' => User::FARMER, 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($this->owner);
        $this->farm = Farm::forceCreate(['user_id' => $this->owner->id, 'name' => 'QA', 'location' => 'Test']);
        $this->field = $this->farm->fields()->create(['name' => 'QA', 'location' => 'Test', 'area' => '1', 'area_unit' => 'acre']);
        $this->cycle = $this->field->cycles()->create();
        $this->cycle->forceFill(['budget_pkr' => '200000.00'])->save();
        $this->url = '/api/v1/farms/'.$this->farm->id.'/fields/'.$this->field->id.'/cycles/'.$this->cycle->id.'/expenses';
    }

    protected function createExpense(array $changes = []): int
    {
        return $this->postJson($this->url, [...$this->draft, 'submission_key' => bin2hex(random_bytes(16)), ...$changes])->assertCreated()->json('data.id');
    }

    public function test_at28_and_estimate_confirmation_do_not_count_records_twice(): void
    {
        $this->createExpense();
        $this->createExpense(['category' => 'storage', 'amount_pkr' => '12000.00']);
        $this->createExpense(['category' => 'commission', 'amount_pkr' => '8000.00']);
        $key = 'estimated-creation-0001';
        $id = $this->createExpense(['submission_key' => $key, 'status' => 'estimated', 'amount_pkr' => '90000.01']);
        $this->postJson($this->url, [...$this->draft, 'submission_key' => $key, 'status' => 'estimated', 'amount_pkr' => '90000.01'])->assertOk()->assertJsonPath('data.id', $id);
        $this->getJson($this->url.'?phase=selling')->assertJsonCount(1, 'data')->assertJsonPath('budget.spent_pkr', '120000.00')
            ->assertJsonPath('budget.remaining_pkr', '80000.00')->assertJsonPath('budget.utilization_pct', '60.00')
            ->assertJsonPath('budget.phases.harvest_post_harvest', '12000.00');
        $confirm = $this->url.'/'.$id.'/confirm-actual';
        $this->postJson($confirm, ['version' => 1, 'amount_pkr' => '81000.10'])->assertOk()->assertJsonPath('data.id', $id)->assertJsonPath('data.status', 'actual');
        $this->postJson($confirm, ['version' => 1])->assertConflict();
        $this->assertDatabaseCount('expenses', 4);
        $this->assertDatabaseCount('record_corrections', 1);
        $this->getJson($this->url)->assertJsonPath('budget.overrun_pkr', '1000.10')->assertJsonPath('budget.remaining_pkr', '-1000.10')->assertJsonPath('budget.spent_pkr', '201000.10');
    }

    public function test_shared_estimate_respects_both_crop_budgets_and_atomic_caps(): void
    {
        $peer = $this->field->cycles()->create();
        $peer->forceFill(['budget_pkr' => '10000.00'])->save();
        $peerUrl = str_replace('/cycles/'.$this->cycle->id.'/', '/cycles/'.$peer->id.'/', $this->url);
        $id = $this->createExpense(['amount_pkr' => '15000', 'status' => 'estimated', 'is_shared' => true, 'category' => 'other', 'phase' => 'selling']);
        $sharesUrl = $this->url.'/'.$id.'/crop-shares';
        $rows = [['cycle_id' => $this->cycle->id, 'amount_pkr' => '9000.00'], ['cycle_id' => $peer->id, 'amount_pkr' => '4000.00']];
        $this->putJson($sharesUrl, ['version' => 1, 'shares' => $rows])->assertOk()->assertJsonPath('data.unallocated_pkr', '2000.00');
        $this->getJson($peerUrl)->assertJsonPath('data.0.crop_amount_pkr', '4000.00')->assertJsonPath('budget.actual_count', 0);
        $this->getJson($this->url)->assertJsonPath('budget.spent_pkr', '0.00');
        $confirm = $this->url.'/'.$id.'/confirm-actual';
        $this->postJson($confirm, ['version' => 2, 'amount_pkr' => '12999.99'])->assertConflict()->assertJsonPath('code', 'share_cap');
        $this->getJson($sharesUrl)->assertJsonPath('data.status', 'estimated')->assertJsonPath('data.version', 2);
        $rejected = $rows;
        $rejected[1]['amount_pkr'] = '6000.01';
        $this->putJson($sharesUrl, ['version' => 2, 'shares' => $rejected])->assertUnprocessable()->assertJsonValidationErrors('shares.1.amount_pkr');
        $this->putJson($sharesUrl, ['version' => 2, 'shares' => [['cycle_id' => 99999, 'amount_pkr' => '2.00']]])->assertUnprocessable()->assertJsonValidationErrors('shares.0.cycle_id');
        $peer->forceFill(['status' => 'completed'])->save();
        $this->postJson($confirm, ['version' => 2])->assertConflict();
        $this->putJson($sharesUrl, ['version' => 2, 'shares' => []])->assertConflict();
        $peer->forceFill(['status' => 'harvested'])->save();
        $this->postJson($confirm, ['version' => 2, 'amount_pkr' => '14000'])->assertOk()->assertJsonPath('data.id', $id)
            ->assertJsonPath('budgets.'.$peer->id.'.spent_pkr', '4000.00')->assertJsonPath('budgets.'.$this->cycle->id.'.spent_pkr', '9000.00');
        $this->getJson($sharesUrl)->assertJsonPath('data.unallocated_pkr', '1000.00');
        $this->postJson($confirm, ['version' => 2])->assertConflict();
        $this->assertDatabaseCount('expenses', 1);
        $this->assertDatabaseCount('expense_crop_shares', 2);
        $this->putJson($sharesUrl, ['version' => 3, 'shares' => []])->assertOk()->assertJsonPath('data.unallocated_pkr', '14000.00')
            ->assertJsonPath('budgets.'.$peer->id.'.spent_pkr', '0.00');
        $this->getJson($peerUrl)->assertJsonCount(0, 'data');
        $this->getJson($this->url)->assertJsonPath('budget.actual_count', 0);
    }

    public function test_converting_an_actual_direct_expense_to_shared_replaces_its_contribution(): void
    {
        $peer = $this->field->cycles()->create();
        $id = $this->createExpense(['amount_pkr' => '15000']);
        $this->getJson($this->url)->assertJsonPath('budget.spent_pkr', '15000.00');
        $url = $this->url.'/'.$id.'/crop-shares';
        $rows = [['cycle_id' => $this->cycle->id, 'amount_pkr' => '9000'], ['cycle_id' => $peer->id, 'amount_pkr' => '4000']];
        $this->putJson($url, ['version' => 1, 'shares' => $rows])->assertOk()
            ->assertJsonPath('data.allocated_pkr', '13000.00')->assertJsonPath('data.unallocated_pkr', '2000.00')
            ->assertJsonPath('budgets.'.$this->cycle->id.'.actual_count', 1)->assertJsonPath('budgets.'.$peer->id.'.spent_pkr', '4000.00');
        $this->putJson($url, ['version' => 1, 'shares' => []])->assertConflict();
        $this->putJson($this->url.'/'.$id, [...$this->draft, 'version' => 2, 'amount_pkr' => '1000'])->assertConflict();
        Sanctum::actingAs(User::create(['name' => 'Other', 'phone' => '03000000421', 'role' => User::FARMER, 'password' => 'fixture', 'account_status' => 'active']));
        $this->getJson($url)->assertForbidden();
        $this->putJson($url, ['version' => 2, 'shares' => []])->assertForbidden();
    }

    public function test_share_replacement_and_audit_roll_back_if_expense_update_fails(): void
    {
        $id = $this->createExpense(['amount_pkr' => '100.00']);
        $url = "$this->url/$id/crop-shares";
        $original = [['cycle_id' => $this->cycle->id, 'amount_pkr' => '40.00']];
        $this->putJson($url, ['version' => 1, 'shares' => $original])->assertOk();
        Expense::updating(function () {
            throw new \RuntimeException('Injected transaction failure');
        });
        $this->putJson($url, ['version' => 2, 'shares' => []])->assertServerError();
        $this->getJson($url)->assertJsonPath('data.version', 2)->assertJsonPath('data.allocated_pkr', '40.00');
        $this->getJson($this->url)->assertJsonPath('budget.spent_pkr', '40.00');
        $this->assertDatabaseCount('record_corrections', 1);
    }

    public function test_competing_confirmation_and_share_update_use_the_same_mysql_lock(): void
    {
        $db = DB::class;
        $primary = $db::getDefaultConnection();
        if ($db::connection()->getDriverName() !== 'mysql') {
            $this->markTestSkipped('Requires two InnoDB connections.');
        }
        $settings = config('database.connections.'.$primary);
        config(['database.connections.share_writer' => $settings, 'database.connections.confirm_writer' => $settings]);
        $db::setDefaultConnection('share_writer');
        $owner = User::create(['name' => 'QA', 'phone' => '03000000499', 'role' => User::FARMER, 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($owner);
        $farm = Farm::forceCreate(['user_id' => $owner->id, 'name' => 'Allocation race', 'location' => 'Test']);
        $field = $farm->fields()->create(['name' => 'West', 'location' => 'Test', 'area' => '1', 'area_unit' => 'acre']);
        $cycle = $field->cycles()->create();
        $path = "/api/v1/farms/$farm->id/fields/$field->id/cycles/$cycle->id/expenses";
        $id = $this->postJson($path, [...$this->draft, 'amount_pkr' => '100.00', 'status' => 'estimated', 'submission_key' => 'race-expense-00001'])->assertCreated()->json('data.id');
        $confirm = "$path/$id/confirm-actual";
        $blocked = false;
        try {
            $db::connection('confirm_writer')->statement('SET SESSION innodb_lock_wait_timeout = 1');
            Expense::updating(function () use ($db, $confirm, &$blocked) {
                if ($blocked) {
                    return;
                }
                $db::setDefaultConnection('confirm_writer');
                try {
                    $this->withoutExceptionHandling()->postJson($confirm, ['version' => 1, 'amount_pkr' => '40.00']);
                } catch (QueryException $e) {
                    $this->assertSame(1205, $e->errorInfo[1]);
                    $blocked = true;
                } finally {
                    $this->withExceptionHandling();
                    $db::setDefaultConnection('share_writer');
                }
            });
            $this->putJson("$path/$id/crop-shares", ['version' => 1, 'shares' => [['cycle_id' => $cycle->id, 'amount_pkr' => '60.00']]])->assertOk();
            $this->assertTrue($blocked);
            $db::setDefaultConnection('confirm_writer');
            $this->postJson($confirm, ['version' => 1])->assertConflict();
            $this->postJson($confirm, ['version' => 2, 'amount_pkr' => '40.00'])->assertConflict();
            $this->postJson($confirm, ['version' => 2, 'amount_pkr' => '65.00'])->assertOk();
            $this->getJson($path)->assertJsonPath('budget.spent_pkr', '60.00')->assertJsonCount(1, 'data');
        } finally {
            $db::setDefaultConnection('share_writer');
            $db::table('record_corrections')->where('actor_id', $owner->id)->delete();
            $db::table('expense_crop_shares')->where('expense_id', $id)->delete();
            Expense::whereKey($id)->delete();
            $cycle->delete();
            $field->delete();
            $farm->delete();
            $owner->delete();
            $db::setDefaultConnection($primary);
            $db::purge('share_writer');
            $db::purge('confirm_writer');
        }
    }

    public function test_estimates_only_and_exact_overrun_after_corrected_confirmation(): void
    {
        $this->cycle->forceFill(['budget_pkr' => '1000.00'])->save();
        $id = $this->createExpense(['status' => 'estimated', 'amount_pkr' => '250.00']);
        $this->getJson($this->url)->assertJsonPath('budget.actual_count', 0)->assertJsonPath('data.0.amount_pkr', '250.00');
        $this->createExpense(['amount_pkr' => '800.00']);
        $this->getJson($this->url)->assertJsonPath('budget.remaining_pkr', '200.00')->assertJsonPath('budget.utilization_pct', '80.00');
        $this->postJson($this->url.'/'.$id.'/confirm-actual', ['version' => 1, 'amount_pkr' => '225.50'])
            ->assertOk()->assertJsonPath('data.id', $id);
        $this->getJson($this->url)->assertJsonPath('budget.spent_pkr', '1025.50')->assertJsonPath('budget.utilization_pct', '102.55')
            ->assertJsonPath('budget.overrun_pkr', '25.50')->assertJsonPath('budget.actual_count', 2);
    }

    public function test_defaults_explicit_override_other_precision_and_authorization(): void
    {
        foreach (Expense::DEFAULTS as $category => $phase) {
            if ($phase !== null) {
                $id = $this->createExpense(['category' => $category, 'amount_pkr' => '0.10']);
                $this->assertDatabaseHas('expenses', ['id' => $id, 'category' => $category, 'phase' => $phase]);
            }
        }
        $payload = [...$this->draft, 'submission_key' => 'category-check-00001', 'category' => 'other'];
        $this->postJson($this->url, $payload)->assertUnprocessable()->assertJsonValidationErrors('phase');
        $this->postJson($this->url, [...$payload, 'phase' => 'unknown'])->assertUnprocessable()->assertJsonValidationErrors('phase');
        $this->postJson($this->url, [...$payload, 'phase' => 'selling', 'amount_pkr' => 1.1])->assertUnprocessable();
        $id = $this->createExpense(['category' => 'labour', 'phase' => 'harvest_post_harvest', 'amount_pkr' => '5.00']);
        $this->getJson($this->url)->assertJsonPath('budget.phases.harvest_post_harvest', '5.20');
        $this->putJson($this->url.'/'.$id, [...$this->draft, 'category' => 'labour', 'phase' => 'selling', 'amount_pkr' => '6.00', 'version' => 1])->assertOk();
        $this->getJson($this->url)->assertJsonPath('budget.phases.harvest_post_harvest', '0.20')->assertJsonPath('budget.phases.selling', '6.40');
        $this->postJson($this->url, [...$payload, 'phase' => 'selling', 'harvest_id' => 99999])->assertUnprocessable()->assertJsonValidationErrors('harvest_id');
        $this->cycle->forceFill(['budget_pkr' => null])->save();
        $this->getJson($this->url)->assertJsonPath('budget.remaining_pkr', null);
        $this->cycle->forceFill(['budget_pkr' => '0.00', 'status' => 'archived'])->save();
        $this->getJson($this->url)->assertJsonPath('budget.utilization_pct', null)->assertJsonPath('editable', false);
        $this->postJson($this->url, [...$payload, 'phase' => 'selling'])->assertConflict();
        foreach ([User::FARMER, User::PROVIDER] as $i => $role) {
            Sanctum::actingAs(User::create(['name' => 'QA', 'phone' => '0300000041'.$i, 'role' => $role, 'password' => 'fixture', 'account_status' => 'active']));
            $this->getJson($this->url)->assertForbidden();
            $this->getJson($this->url.'/options')->assertForbidden();
            $this->postJson($this->url.'/'.$id.'/confirm-actual',['version' => 1])->assertForbidden();
        }
    }
}
