<?php

namespace App\Services;

use App\Models\Expense;
use App\Models\User;
use Brick\Math\BigDecimal;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class SaleCosts
{
    public function allocated(int $expense, int $cycle)
    {
        return DB::table('sale_expense_allocations as a')->join('sales as s', 's.id', '=', 'a.sale_id')
            ->where('a.expense_id', $expense)->where('s.crop_cycle_id', $cycle);
    }

    private function cap(Expense $e, int $cycle): string
    {
        if (! $e->is_shared) {
            return $e->crop_cycle_id == $cycle ? $e->amount_pkr : '0.00';
        }

        return DB::table('expense_crop_shares')->where('expense_id', $e->id)->where('crop_cycle_id', $cycle)->value('amount_pkr') ?? '0.00';
    }

    public function assign(int $sale, int $cycle, int $expense, string $value, string $field): void
    {
        $e = Expense::lockForUpdate()->find($expense);
        $n = BigDecimal::of($value);
        if (! $e || $e->status !== 'actual' || $e->phase !== 'selling' || ! $n->isPositive() ||
          $n->plus((string) $this->allocated($expense, $cycle)->sum('a.amount_pkr'))->isGreaterThan($this->cap($e, $cycle))) {
            throw ValidationException::withMessages([$field => 'Select a confirmed selling expense and an amount within its remaining crop share.']);
        }
        DB::table('sale_expense_allocations')->insert(['sale_id' => $sale, 'expense_id' => $expense, 'amount_pkr' => (string) $n->toScale(2)]);
    }

    public function state(User $actor, int $cycle, int $expense): array
    {
        app(SaleLedger::class)->cycle($actor, $cycle);
        $e = app(CropBudget::class)->items($cycle)->where('expenses.id', $expense)->firstOrFail();
        abort_unless($e->phase === 'selling' && $e->status !== 'not_incurred', 422);
        $alloc = $this->allocated($expense, $cycle)->orderBy('sale_id')->pluck('a.amount_pkr', 'sale_id');
        $used = BigDecimal::zero();
        foreach ($alloc as $n) {
            $used = $used->plus($n);
        }
        $cap = $this->cap($e, $cycle);
        $cropTotal = $e->is_shared ? (string) DB::table('expense_crop_shares')->where('expense_id', $expense)->sum('amount_pkr') : $e->amount_pkr;
        $targets = DB::table('sales')->where('farmer_id', $actor->id)->where('crop_cycle_id', $cycle)->orderByDesc('id')->get(['id', 'buyer', 'sale_date']);
        foreach ($targets as $t) {
            $t->allocated_pkr = $alloc[$t->id] ?? null;
        }

        return ['id' => $e->id, 'version' => $e->version, 'status' => $e->status, 'category' => $e->category, 'original_pkr' => $e->amount_pkr, 'crop_cap_pkr' => $cap,
            'unallocated_crop_pkr' => SaleLedger::money(BigDecimal::of($e->amount_pkr)->minus($cropTotal)), 'allocated_pkr' => SaleLedger::money($used),
            'available_pkr' => SaleLedger::money(BigDecimal::of($cap)->minus($used)), 'sales' => $targets];
    }

    public function replace(User $actor, int $cycle, int $expense, array $v): array
    {
        return DB::transaction(function () use ($actor, $cycle, $expense, $v) {
            User::whereKey($actor->id)->lockForUpdate()->firstOrFail();
            $ledger = app(SaleLedger::class);
            $ledger->lockCycle($actor, $cycle);
            $before = $this->state($actor, $cycle, $expense);
            $e = Expense::lockForUpdate()->findOrFail($expense);
            $ledger->lockCycle($actor, $e->crop_cycle_id);
            abort_unless($e->status === 'actual' && $e->version == (int) $v['version'], 409);
            $ids = DB::table('sales')->where('crop_cycle_id', $cycle)->where('farmer_id', $actor->id)->pluck('id');
            DB::table('sale_expense_allocations')->where('expense_id', $expense)->whereIn('sale_id', $ids)->delete();
            foreach ($v['rows'] as $i => $line) {
                if (! $ids->contains($line['sale_id'])) {
                    throw ValidationException::withMessages(["rows.$i.sale_id" => 'Select an owned sale of this crop.']);
                }
                $this->assign($line['sale_id'], $cycle, $expense, $line['amount_pkr'], "rows.$i.amount_pkr");
            }
            $e->increment('version');
            $after = $this->state($actor, $cycle, $expense);
            $previous = collect($before['sales'])->pluck('allocated_pkr', 'id');
            foreach ($after['sales'] as $target) {
                if ($target->allocated_pkr !== $previous[$target->id]) {
                    $this->invalidate([$target->id]);
                }
            }
            app(ExpenseLedger::class)->audit($actor, $e, $before, $after);

            return $after;
        }, 3);
    }

    public function expenseChanged(int $expense, ?int $cycle = null): void
    {
        $q = DB::table('sale_expense_allocations as a')->join('sales as s', 's.id', '=', 'a.sale_id')->where('expense_id', $expense);
        if ($cycle !== null) {
            $q->where('s.crop_cycle_id', $cycle);
        }
        $this->invalidate($q->pluck('sale_id')->all());
    }

    private function invalidate(array $ids): void
    {
        DB::table('sales')->whereIn('id', $ids)->update(['version' => DB::raw('version+1'), 'costs_complete' => false, 'costs_confirmed_at' => null, 'costs_confirmed_by' => null, 'updated_at' => now()]);
    }

    public function protectExpense(Expense $e, array $values): void
    {
        $allocated = (string) DB::table('sale_expense_allocations')->where('expense_id', $e->id)->sum('amount_pkr');
        if (BigDecimal::of($allocated)->isPositive() && ($values['status'] !== 'actual' || ($values['phase'] ?? $e->phase) !== 'selling' || BigDecimal::of($allocated)->isGreaterThan($values['amount_pkr']))) {
            abort(409);
        }
    }

    public function protectShares(int $expense, array $shares): void
    {
        $caps = array_column($shares, 'amount_pkr', 'crop_cycle_id');
        $used = DB::table('sale_expense_allocations as a')->join('sales as s', 's.id', '=', 'a.sale_id')->where('expense_id', $expense)->groupBy('s.crop_cycle_id')
            ->get(['s.crop_cycle_id', DB::raw('SUM(a.amount_pkr) AS assigned')]);
        foreach ($used as $row) {
            abort_if(BigDecimal::of($row->assigned)->isGreaterThan($caps[$row->crop_cycle_id] ?? '0'), 409);
        }
    }
}
