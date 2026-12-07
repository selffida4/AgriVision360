<?php

namespace Tests\Feature;

use App\Models\CropCycle;
use App\Models\Farm;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ActivitiesTest extends TestCase
{
    use RefreshDatabase;

    private function actor(string $phone, string $role = User::FARMER): User
    {
        $u = User::create(['name' => 'Fixture', 'phone' => $phone, 'role' => $role, 'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($u);

        return $u;
    }

    public function test_authorized_calendar_transitions_and_reminder_projection(): void
    {
        $this->travelTo(Carbon::parse('2026-12-07 21:00:00', 'UTC'));
        $zone = ['offset_minutes' => 300];
        $q = '?offset_minutes=300';
        $this->getJson('/api/v1/activities'.$q)->assertUnauthorized();
        $owner = $this->actor('03010000001');
        $farm = new Farm(['name' => 'North', 'location' => 'Vehari']);
        $farm->user_id = $owner->id;
        $farm->save();
        $field = $farm->fields()->create(['name' => 'Plot', 'location' => 'North', 'area' => '2', 'area_unit' => 'acre']);
        $cycle = $field->cycles()->create();
        $collection = "/api/v1/farms/$farm->id/fields/$field->id/cycles/$cycle->id/activities";
        $this->postJson($collection, $zone + ['type' => 'invalid', 'planned_date' => 'bad'])->assertUnprocessable()->assertJsonValidationErrors(['type', 'planned_date']);
        $id = $this->postJson($collection, $zone + ['type' => 'planting', 'planned_date' => '2026-12-07'])->assertCreated()->assertJsonPath('data.overdue', true)->json('data.id');
        $path = '/api/v1/activities/'.$id;
        $this->getJson('/api/v1/activities'.$q.'&status=overdue&date=2026-12-07&cycle='.$cycle->id)->assertOk()->assertJsonCount(1, 'data');
        $this->postJson($path.'/postpone', $zone + ['version' => 1, 'planned_date' => '2026-12-06'])->assertUnprocessable();
        $this->postJson($path.'/postpone', $zone + ['version' => 1, 'planned_date' => '2026-12-09'])->assertOk()->assertJsonPath('data.status', 'postponed')->assertJsonPath('data.overdue', false);
        $this->putJson($path, $zone + ['version' => 2, 'type' => 'irrigation', 'planned_date' => '2026-12-10', 'description' => 'Check water'])->assertOk()->assertJsonPath('data.version', 3);
        $this->postJson($path.'/cancel', $zone + ['version' => 1])->assertConflict();
        $this->getJson('/api/v1/activities/reminders'.$q)->assertOk()->assertJsonPath('data.0.id', $id);
        $this->actor('03010000002');
        $this->getJson($path.$q)->assertNotFound();
        $this->getJson('/api/v1/activities/reminders'.$q)->assertJsonCount(0, 'data');
        $this->postJson($collection, $zone + ['type' => 'other', 'planned_date' => '2026-12-08'])->assertForbidden();
        $this->actor('03010000003', User::PROVIDER);
        $this->getJson('/api/v1/activities'.$q)->assertForbidden();
        Sanctum::actingAs($owner);
        $this->postJson($path.'/complete', $zone + ['version' => 3])->assertOk()->assertJsonPath('data.completion_date', '2026-12-08')->assertJsonPath('data.overdue', false);
        $this->getJson('/api/v1/activities/reminders'.$q)->assertJsonCount(0, 'data');
        $other = $this->postJson($collection, $zone + ['type' => 'other', 'planned_date' => '2026-12-08'])->assertCreated()->json('data.id');
        $this->postJson('/api/v1/activities/'.$other.'/cancel', $zone + ['version' => 1])->assertOk()->assertJsonPath('data.status', 'cancelled');
        $pending = $this->postJson($collection, $zone + ['type' => 'harvesting', 'planned_date' => '2026-12-09'])->assertCreated()->json('data.id');
        CropCycle::whereKey($cycle->id)->update(['status' => 'completed']);
        $this->getJson('/api/v1/activities/reminders'.$q)->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/activities/'.$pending.$q)->assertJsonPath('data.read_only', true);
        $this->postJson('/api/v1/activities/'.$pending.'/cancel',$zone + ['version' => 1])->assertConflict();
    }
}
