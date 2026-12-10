<?php

namespace App\Services;

use App\Models\Activity;
use App\Models\CropCycle;
use App\Models\Expense;
use App\Models\Harvest;
use App\Models\User;
use Brick\Math\BigDecimal;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ExpenseLedger
{
    public function save(User $actor, CropCycle $cycle, array $input, ?int $id, bool $confirm): array
    {
        $expense = $id === null ? new Expense : Expense::where('crop_cycle_id', $cycle->id)->lockForUpdate()->findOrFail($id);
        abort_if($expense->status === 'not_incurred', 409);
        if ($confirm) {
            $values = ['status' => 'actual', 'amount_pkr' => $input['amount_pkr'] ?? $expense->amount_pkr];
        } else {
            $values = [
                'amount_pkr' => $input['amount_pkr'], 'expense_date' => $input['expense_date'], 'category' => $input['category'],
                'phase' => $input['phase'] ?? Expense::DEFAULTS[$input['category']], 'status' => $input['status'],
                'description' => $input['description'] ?? null, 'activity_id' => $input['activity_id'] ?? null, 'harvest_id' => $input['harvest_id'] ?? null,
            ];
        }
        $values['amount_pkr'] = (string) BigDecimal::of($values['amount_pkr'])->toScale(2);
        if ($id === null) {
            $values['is_shared'] = (bool) ($input['is_shared'] ?? false);
            $hash = hash('sha256', json_encode($values, JSON_THROW_ON_ERROR));
            $existing = Expense::where('crop_cycle_id', $cycle->id)->where('submission_key', $input['submission_key'])->first();
            if ($existing) {
                if (! hash_equals($existing->submission_hash, $hash)) {
                    $this->conflict('submission_changed');
                }

                return [$existing, false];
            }
            $expense->forceFill(['crop_cycle_id' => $cycle->id, 'submission_key' => $input['submission_key'], 'submission_hash' => $hash]);
        }
        if (! HarvestStock::editable($cycle)) {
            $this->conflict('archived_read_only');
        }
        if ($expense->exists) {
            app(SaleCosts::class)->protectExpense($expense, $values);
            $allocated = DB::table('expense_crop_shares')->where('expense_id', $expense->id)->sum('amount_pkr');
            if (BigDecimal::of($values['amount_pkr'])->isLessThan((string) $allocated)) {
                $this->conflict('share_cap');
            }
            if ($expense->version !== (int) $input['version']) {
                $this->conflict('stale_version');
            }
            if (($confirm && $expense->status !== 'estimated') || (! $confirm && $expense->status !== $values['status'])) {
                $this->conflict('invalid_expense_transition');
            }
        }
        foreach (['activity_id' => Activity::class, 'harvest_id' => Harvest::class] as $key => $model) {
            if (isset($values[$key]) && ! $model::where('crop_cycle_id', $cycle->id)->whereKey($values[$key])->exists()) {
                throw ValidationException::withMessages([$key => ['Select a record from this crop cycle.']]);
            }
        }
        $created = ! $expense->exists;
        if (! $created && (! BigDecimal::of($expense->amount_pkr)->isEqualTo($values['amount_pkr']) || $expense->phase !== ($values['phase'] ?? $expense->phase) || $expense->category !== ($values['category'] ?? $expense->category))) {
            app(SaleCosts::class)->expenseChanged($expense->id);
        }
        if (! $created) {
            $this->audit($actor, $expense, $expense->only(array_keys($values)), $values);
            $expense->version++;
        }
        $expense->forceFill($values)->save();

        return [$expense->refresh(), $created];
    }

    public function audit(User $actor, Expense $expense, array $before, array $after): void
    {
        DB::table('record_corrections')->insert(['actor_id' => $actor->id, 'record_type' => 'expense', 'record_id' => $expense->id,
            'before_values' => json_encode($before, JSON_THROW_ON_ERROR), 'after_values' => json_encode($after, JSON_THROW_ON_ERROR), 'created_at' => now()]);
    }

    public function conflict(string $code): never
    {
        throw new HttpResponseException(response()->json(['code' => $code], 409));
    }
}
