<?php

namespace App\Services;

use App\Models\CropCycle;
use App\Models\Expense;
use App\Models\Farm;
use App\Models\Field;
use App\Models\User;
use Brick\Math\BigDecimal;
use Closure;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ExpenseAllocation
{
    public function __construct(private ExpenseLedger $ledger, private CropBudget $budget) {}

    // Expense writers for an owner take this lock before discovering the previous recipients.
    // Then acquire every affected hierarchy in the same farm → field → cycle order as Stage 2 writers.
    public function write(User $owner, Farm $farm, int $field, int $cycle, ?int $expense, array $shares, Closure $action): mixed
    {
        return DB::transaction(function () use ($owner, $farm, $field, $cycle, $expense, $shares, $action) {
            User::whereKey($owner->id)->lockForUpdate()->firstOrFail();
            abort_unless((int) $farm->user_id === $owner->id, 403);
            $previous = $expense === null ? [] : DB::table('expense_crop_shares')->join('expenses', 'expenses.id', '=', 'expense_crop_shares.expense_id')
                ->where('expense_id', $expense)->where('expenses.crop_cycle_id', $cycle)->pluck('expense_crop_shares.crop_cycle_id')->all();
            $ids = array_unique([$cycle, ...$previous, ...array_column($shares, 'cycle_id')]);
            $paths = CropCycle::join('fields', 'fields.id', '=', 'crop_cycles.field_id')->join('farms', 'farms.id', '=', 'fields.farm_id')
                ->where('farms.user_id', $owner->id)->whereIn('crop_cycles.id', $ids)
                ->get(['crop_cycles.id', 'fields.id as field_id', 'farms.id as farm_id'])->keyBy('id');
            $source = $paths->get($cycle);
            abort_unless($source && (int) $source->farm_id === $farm->id && (int) $source->field_id === $field, 404);
            foreach ($shares as $index => $share) {
                if (! $paths->has($share['cycle_id'])) {
                    throw ValidationException::withMessages(["shares.$index.cycle_id" => ['Select an owned crop cycle.']]);
                }
            }
            $farms = Farm::whereIn('id', $paths->pluck('farm_id'))->orderBy('id')->lockForUpdate()->get();
            $fields = Field::whereIn('id', $paths->pluck('field_id'))->orderBy('id')->lockForUpdate()->get();
            $cycles = CropCycle::whereIn('id', $ids)->orderBy('id')->lockForUpdate()->get()->keyBy('id');
            if ($cycles->count() !== count($ids) || $farms->contains(fn ($f) => $f->archived_at !== null) || $fields->contains(fn ($f) => $f->archived_at !== null)
                || $cycles->contains(fn ($c) => ! HarvestStock::editable($c))) {
                $this->ledger->conflict('archived_read_only');
            }

            return $action($cycles->get($cycle), $cycles);
        }, 3);
    }

    public function state(Expense $expense): array
    {
        $shares = DB::table('expense_crop_shares')->where('expense_id', $expense->id)->orderBy('id')->get(['crop_cycle_id as cycle_id', 'amount_pkr']);
        $allocated = BigDecimal::of('0.00');
        foreach ($shares as $row) {
            $allocated = $allocated->plus($row->amount_pkr);
        }

        return ['expense_id' => $expense->id, 'amount_pkr' => $expense->amount_pkr, 'status' => $expense->status, 'is_shared' => (bool) $expense->is_shared,
            'version' => $expense->version, 'shares' => $shares, 'allocated_pkr' => (string) $allocated, 'unallocated_pkr' => (string) BigDecimal::of($expense->amount_pkr)->minus($allocated)];
    }

    public function replace(User $actor, Expense $expense, array $input): array
    {
        abort_if($expense->status === 'not_incurred', 409);
        if ($expense->version !== (int) $input['version']) {
            $this->ledger->conflict('stale_version');
        }
        $sum = BigDecimal::of('0.00');
        $rows = [];
        foreach ($input['shares'] as $index => $share) {
            $amount = BigDecimal::of($share['amount_pkr'])->toScale(2);
            $sum = $sum->plus($amount);
            if (! $amount->isPositive() || $sum->isGreaterThan($expense->amount_pkr)) {
                throw ValidationException::withMessages(["shares.$index.amount_pkr" => ['Enter a positive share within the original expense cap.']]);
            }
            $rows[] = ['expense_id' => $expense->id, 'crop_cycle_id' => (int) $share['cycle_id'], 'amount_pkr' => (string) $amount];
        }
        $before = $this->state($expense);
        $oldCaps = $expense->is_shared ? collect($before['shares'])->pluck('amount_pkr', 'cycle_id')->all() : [$expense->crop_cycle_id => $expense->amount_pkr];
        $newCaps = array_column($rows, 'amount_pkr', 'crop_cycle_id');
        foreach (array_unique([...array_keys($oldCaps), ...array_keys($newCaps)]) as $cycleId) {
            if (! BigDecimal::of($oldCaps[$cycleId] ?? '0')->isEqualTo($newCaps[$cycleId] ?? '0')) {
                app(SaleCosts::class)->expenseChanged($expense->id, $cycleId);
            }
        }
        app(SaleCosts::class)->protectShares($expense->id, $rows);
        $query = DB::table('expense_crop_shares')->where('expense_id', $expense->id);
        $query->whereNotIn('crop_cycle_id', array_column($rows, 'crop_cycle_id'))->delete();
        if ($rows) {
            DB::table('expense_crop_shares')->upsert($rows, ['expense_id', 'crop_cycle_id'], ['amount_pkr']);
        }
        $expense->forceFill(['is_shared' => true, 'version' => $expense->version + 1])->save();
        $after = $this->state($expense);
        $this->ledger->audit($actor, $expense, $before, $after);

        return $after;
    }

    public function summaries(Collection $cycles): array
    {
        return ['affected_cycles' => $cycles->keys()->values(), 'budgets' => $cycles->mapWithKeys(fn ($cycle) => [$cycle->id => $this->budget->summary($cycle)])];
    }
}
