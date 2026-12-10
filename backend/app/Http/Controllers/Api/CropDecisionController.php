<?php

namespace App\Http\Controllers\Api;

use App\Models\CropCycle;
use App\Models\Expense;
use App\Models\Farm;
use App\Models\Field;
use App\Models\Harvest;
use App\Models\User;
use App\Services\CropReport;
use App\Services\ExpenseAllocation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CropDecisionController
{
    public function transition(Request $r, int $id, string $action, CropReport $reports)
    {
        $owner = $r->user();
        $path = $reports->owned($owner)->where('crop_cycles.id', $id)->firstOrFail();
        $input = $r->validate($action === 'close' ? ['sales_recorded' => 'required|accepted', 'expenses_recorded' => 'required|accepted', 'exclude_unsold' => 'required|accepted', 'revision' => 'required|string|size:64'] :
        ['confirmed' => 'required|accepted', 'reason' => 'required|string|max:2000', 'revision' => 'required|string|size:64']);

        return DB::transaction(function () use ($path, $owner, $id, $action, $input, $reports) {
            User::whereKey($owner->id)->lockForUpdate()->firstOrFail();
            $farm = Farm::where('user_id', $owner->id)->lockForUpdate()->findOrFail($path->farm_id);
            $field = Field::where('farm_id', $farm->id)->lockForUpdate()->findOrFail($path->field_id);
            $cycle = CropCycle::where('field_id', $field->id)->lockForUpdate()->findOrFail($id);
            abort_if($farm->archived_at || $field->archived_at || $cycle->status === 'archived', 409);
            // Stock writers take this same batch lock before changing reservations or losses.
            Harvest::where('crop_cycle_id', $id)->orderBy('id')->lockForUpdate()->get(['id']);
            $crop = $reports->owned($owner)->where('crop_cycles.id', $id)->firstOrFail();
            $ready = $reports->readiness($crop);
            abort_unless(hash_equals($ready['revision'], $input['revision']), 409);
            if ($action === 'close') {
                abort_unless($ready['can_close'], 409);
                $cycle->status = 'completed';
            } else {
                abort_unless($cycle->status === 'completed' && $cycle->harvesting_complete, 409);
                $cycle->status = 'harvested';
            }
            $cycle->save();
            DB::table('crop_decisions')->insert(['actor_id' => $owner->id, 'crop_cycle_id' => $id, 'action' => $action, 'reason' => $input['reason'] ?? null,
                'created_at' => now(), 'context' => json_encode(['checklist' => $input, 'before' => $crop->status, 'after' => $cycle->status, 'result_pkr' => $ready['report']['result_pkr'], 'unsold_kg' => $ready['report']['unsold_kg']], JSON_THROW_ON_ERROR)]);
            $crop->status = $cycle->status;

            return response()->json(['data' => $reports->readiness($crop)]);
        }, 3);
    }

    public function notIncurred(Request $r, int $id, ExpenseAllocation $allocation, CropReport $reports)
    {
        $owner = $r->user();
        abort_unless($owner->role === User::FARMER, 403);
        $input = $r->validate(['confirmed' => 'required|accepted', 'reason' => 'required|string|max:2000', 'version' => 'required|integer|min:1']);
        $expense = Expense::findOrFail($id);
        $path = $reports->owned($owner)->where('crop_cycles.id', $expense->crop_cycle_id)->firstOrFail();

        return $allocation->write($owner, Farm::findOrFail($path->farm_id), $path->field_id, $path->id, $id, [], function ($cycle, $cycles) use ($owner, $id, $input, $allocation) {
            $e = Expense::lockForUpdate()->findOrFail($id);
            abort_unless($e->status === 'estimated' && $e->version == (int) $input['version'], 409);
            $before = $allocation->state($e);
            $before['record'] = $e->only(['crop_cycle_id', 'expense_date', 'category', 'phase', 'description', 'activity_id', 'harvest_id', 'created_at', 'updated_at']);
            $e->forceFill(['status' => 'not_incurred', 'version' => $e->version + 1])->save();
            DB::table('crop_decisions')->insert(['actor_id' => $owner->id, 'crop_cycle_id' => $cycle->id, 'action' => 'estimate_not_incurred', 'reason' => $input['reason'], 'created_at' => now(),
                'context' => json_encode(['expense_id' => $id, 'before' => $before, 'after_status' => $e->status, 'affected_cycles' => $cycles->keys()], JSON_THROW_ON_ERROR)]);

            return response()->json(['data' => $allocation->state($e)] + $allocation->summaries($cycles));
        });
    }
}
