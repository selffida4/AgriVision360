<?php

namespace Tests\Feature;

use App\Models\CropCycle;
use App\Models\Farm;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FarmHierarchyTest extends TestCase
{
    use RefreshDatabase;

    private int $sequence = 0;

    private function signIn(string $role = User::FARMER): User
    {
        $user = User::create([
            'name' => 'Farm fixture', 'role' => $role, 'phone' => '0300'.str_pad((string) ++$this->sequence, 7, '0', STR_PAD_LEFT),
            'password' => 'fixture', 'account_status' => 'active',
        ]);
        Sanctum::actingAs($user);

        return $user;
    }

    private function farm(): string
    {
        $id = $this->postJson('/api/v1/farms', ['name' => 'North Farm', 'location' => 'Vehari'])
            ->assertCreated()->json('data.id');

        return '/api/v1/farms/'.$id;
    }

    private function field(string $farm): int
    {
        return $this->postJson($farm.'/fields', [
            'name' => 'North Plot', 'location' => 'Canal Road', 'area' => '2.125', 'area_unit' => 'kanal',
        ])->assertCreated()->assertJsonPath('data.area', '2.125000')->json('data.id');
    }

    public function test_farm_crud_parent_validation_authorization_and_atomic_delete(): void
    {
        $this->getJson('/api/v1/farms')->assertUnauthorized();
        $this->signIn();
        $farm = $this->farm();
        $field = $this->field($farm);
        $this->putJson($farm, ['name' => 'Renamed', 'location' => 'Vehari'])->assertOk();
        $this->putJson($farm.'/fields/'.$field, ['name' => 'Plot', 'location' => 'North', 'area' => '3.25', 'area_unit' => 'acre'])
            ->assertOk()->assertJsonPath('data.area_unit', 'acre');
        $this->postJson($farm.'/fields', ['area' => 1.5, 'area_unit' => 'kg', 'farm_id' => 123])
            ->assertUnprocessable()->assertJsonValidationErrors(['name', 'location', 'area', 'area_unit', 'farm_id']);
        $this->getJson($farm)->assertOk()->assertJsonPath('data.fields_count', 1);
        $this->getJson($farm.'/fields/'.$field)->assertOk()->assertJsonPath('data.cycles', []);
        $this->getJson('/api/v1/farms')->assertOk()->assertJsonPath('data.0.name', 'Renamed');
        $owner = auth()->user();
        $this->signIn();
        $otherFarm = $this->farm();
        $this->getJson($farm)->assertForbidden();
        $this->postJson($farm.'/fields', [])->assertForbidden();
        $this->deleteJson($farm, ['fields_count' => 1])->assertForbidden();
        $this->deleteJson($otherFarm.'/fields/'.$field)->assertNotFound();
        $this->signIn(User::PROVIDER);
        $this->getJson('/api/v1/farms')->assertForbidden();
        $this->getJson($farm)->assertForbidden();
        Sanctum::actingAs($owner);
        $this->deleteJson($farm, ['fields_count' => 0])->assertConflict()->assertJsonPath('code', 'field_count_changed');
        $secondField = $this->field($farm);
        $this->postJson($farm.'/fields/'.$secondField.'/archive')->assertOk();
        $this->deleteJson($farm.'/fields/'.$secondField)->assertConflict();
        $this->deleteJson($farm, ['fields_count' => 2])->assertOk();
        $this->assertDatabaseCount('fields', 0);
        $this->assertDatabaseCount('farms', 1);
    }

    public function test_active_and_archived_history_protect_all_siblings_and_archiving_is_read_only(): void
    {
        $this->signIn();
        $farm = $this->farm();
        $field = $this->field($farm);
        $this->field($farm);
        $cycle = new CropCycle;
        $cycle->field_id = $field;
        $cycle->save();
        $this->postJson($farm.'/archive')->assertConflict()->assertJsonPath('code', 'active_cycles');
        $fieldPath = $farm.'/fields/'.$field;
        $this->postJson($fieldPath.'/archive')->assertConflict();
        $this->deleteJson($fieldPath)->assertConflict();
        $cycle->status = 'archived';
        $cycle->save();
        $this->deleteJson($farm, ['fields_count' => 2])->assertConflict()->assertJsonPath('code', 'linked_history');
        $this->assertDatabaseCount('fields', 2);
        $this->assertDatabaseCount('farms', 1);
        $this->postJson($farm.'/archive')->assertOk();
        $this->getJson($fieldPath)->assertOk()->assertJsonPath('data.archived', true)->assertJsonPath('data.cycles.0.id', $cycle->id);
        $this->putJson($farm, ['name' => 'Change', 'location' => 'Town'])->assertConflict();
        $this->deleteJson($fieldPath)->assertConflict();
    }

    public function test_failure_after_child_deletion_rolls_back_the_entire_transaction(): void
    {
        $this->signIn();
        $farm = $this->farm();
        $field = $this->field($farm);
        Farm::deleting(function () {
            throw new \RuntimeException('Simulated write failure');
        });
        $this->deleteJson($farm, ['fields_count' => 1])->assertServerError();
        $this->assertDatabaseHas('fields', ['id' => $field]);
        $this->assertDatabaseCount('farms', 1);
    }

    public function test_confirmed_delete_excludes_a_concurrent_cycle_insert_on_mysql(): void
    {
        if (DB::connection()->getDriverName() !== 'mysql') {
            $this->markTestSkipped('Requires InnoDB row and foreign-key locks.');
        }
        $primary = DB::getDefaultConnection();
        $config = config('database.connections.'.$primary);
        config(['database.connections.farm_writer' => $config, 'database.connections.cycle_writer' => $config]);
        // Use committed setup records so that the contender could insert if the
        // deleting transaction failed to protect this field.
        DB::setDefaultConnection('farm_writer');
        $owner = null;
        $farmId = null;
        try {
            $owner = $this->signIn();
            $url = $this->farm();
            $farmId = (int) basename($url);
            $fieldId = $this->field($url);
            $contender = DB::connection('cycle_writer');
            $contender->statement('SET SESSION innodb_lock_wait_timeout = 1');
            $this->assertTrue($contender->table('fields')->where('id', $fieldId)->exists());
            $blocked = false;
            Farm::deleting(function () use ($fieldId, $contender, &$blocked) {
                try {
                    $contender->table('crop_cycles')->insert(['field_id' => $fieldId, 'status' => 'planned']);
                } catch (QueryException $failure) {
                    $this->assertSame(1205, $failure->errorInfo[1]);
                    $blocked = true;
                }
            });
            $this->deleteJson($url, ['fields_count' => 1])->assertOk();
            $this->assertTrue($blocked);
            $this->assertFalse($contender->table('crop_cycles')->where('field_id', $fieldId)->exists());
        } finally {
            if ($farmId !== null) {
                $fieldIds = DB::table('fields')->where('farm_id', $farmId)->pluck('id');
                DB::table('crop_cycles')->whereIn('field_id', $fieldIds)->delete();
                DB::table('fields')->where('farm_id', $farmId)->delete();
                DB::table('farms')->where('id', $farmId)->delete();
            }
            $owner?->delete();
            DB::setDefaultConnection($primary);
            DB::purge('farm_writer');
            DB::purge('cycle_writer');
        }
    }
}
