<?php

namespace Tests\Feature;

use App\Models\CropCycle;
use App\Models\Farm;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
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
