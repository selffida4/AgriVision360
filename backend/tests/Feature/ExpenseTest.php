<?php

namespace Tests\Feature;

use App\Models\Expense;
use App\Models\Farm;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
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
