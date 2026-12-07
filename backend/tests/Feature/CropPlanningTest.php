<?php

namespace Tests\Feature;

use App\Models\CropCycle;
use App\Models\Farm;
use App\Models\User;
use App\Services\CropPlanning;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CropPlanningTest extends TestCase
{
    use RefreshDatabase;

    public function test_decimal_conversion_is_exact_in_both_units(): void
    {
        $planning = new CropPlanning;
        $this->assertSame('4000.000', $planning->kilograms('100', 'maund'));
        $this->assertSame('0.001', $planning->kilograms('0.000025', 'maund'));
        $this->assertSame('0.125', $planning->kilograms('0.125', 'kg'));
        $this->expectException(ValidationException::class);
        $planning->kilograms('0.00001', 'maund');
    }

    public function test_owner_can_start_then_finish_harvesting_without_harvest_records(): void
    {
        $owner = User::create(['name' => 'Owner', 'phone' => '03000000021', 'role' => User::FARMER, 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($owner);
        $farm = new Farm(['name' => 'Canal', 'location' => 'Vehari']);
        $farm->user_id = $owner->id;
        $farm->save();
        $field = $farm->fields()->create(['name' => 'North', 'location' => 'North', 'area' => '1.0', 'area_unit' => 'acre']);
        $cycle = $field->cycles()->create();
        $path = '/api/v1/farms/'.$farm->id.'/fields/'.$field->id.'/cycles';
        $this->getJson($path)->assertOk()->assertJsonCount(12, 'crop_suggestions');
        $required = ['crop' => 'Local trial crop', 'season' => 'Rabi', 'sowing_date' => '2026-11-05'];
        $fresh = $this->postJson($path, $required)->assertCreated()->assertJsonPath('data.budget_pkr', null)
            ->assertJsonPath('data.expected_quantity', null)->json('data.id');
        $plan = $required + ['expected_quantity' => '2.000025', 'quantity_unit' => 'maund', 'budget_pkr' => '15000.10', 'expected_harvest_date' => '2027-04-01'];
        $this->putJson($path.'/'.$fresh, $plan)->assertOk()->assertJsonPath('data.expected_kg', '80.001');
        $this->getJson($path.'/'.$fresh)->assertOk()->assertJsonPath('data.expected_quantity', '2.000025')->assertJsonPath('data.quantity_unit', 'maund')->assertJsonPath('data.budget_pkr', '15000.10');
        $this->putJson($path.'/'.$fresh, [...$plan, 'budget_pkr' => 1.2, 'expected_harvest_date' => '2020-01-01', 'quantity_unit' => 'acre'])->assertUnprocessable()
            ->assertJsonValidationErrors(['budget_pkr', 'expected_harvest_date', 'quantity_unit']);
        $this->postJson($path.'/'.$fresh.'/archive')->assertConflict();
        CropCycle::whereKey($fresh)->update(['status' => 'completed']);
        $this->postJson($path.'/'.$fresh.'/archive')->assertOk()->assertJsonPath('data.status', 'archived');
        $this->postJson($path.'/'.$cycle->id.'/harvest-complete')->assertConflict();
        $this->postJson($path.'/'.$cycle->id.'/start')->assertOk()->assertJsonPath('data.status', 'growing');
        $this->postJson($path.'/'.$cycle->id.'/harvest-complete')->assertOk()->assertJsonPath('data.harvesting_complete', true);
        $this->postJson($path.'/'.$cycle->id.'/harvest-complete')->assertConflict();
        $this->getJson($path.'/'.$cycle->id)->assertOk()->assertJsonPath('data.status', 'harvested');
        $other = User::create(['name' => 'Other', 'phone' => '03000000022', 'role' => User::FARMER, 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($other);
        $this->getJson($path.'/'.$cycle->id)->assertForbidden();
    }
}
