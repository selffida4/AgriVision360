<?php

namespace App\Services;

use App\Models\CropCycle;
use App\Models\Expense;
use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;

class CropBudget
{
    public function summary(CropCycle $cycle): array
    {
        $rows = Expense::where('crop_cycle_id', $cycle->id)->where('status', 'actual')
            ->selectRaw('phase, SUM(amount_pkr) AS amount, COUNT(*) AS entries')->groupBy('phase')->get();
        $phases = array_fill_keys(Expense::PHASES, '0.00');
        $spent = BigDecimal::of('0.00');
        foreach ($rows as $row) {
            $amount = BigDecimal::of($row->amount)->toScale(2);
            $phases[$row->phase] = (string) $amount;
            $spent = $spent->plus($amount);
        }
        $planned = $cycle->budget_pkr === null ? null : BigDecimal::of($cycle->budget_pkr)->toScale(2);
        $remaining = $planned?->minus($spent);

        return [
            'planned_pkr' => $planned === null ? null : (string) $planned, 'spent_pkr' => (string) $spent,
            'actual_count' => (int) $rows->sum('entries'), 'remaining_pkr' => $remaining === null ? null : (string) $remaining,
            'overrun_pkr' => $remaining === null ? null : ($remaining->isNegative() ? (string) $remaining->negated() : '0.00'),
            'utilization_pct' => $planned?->isPositive() ? (string) $spent->multipliedBy(100)->dividedBy($planned, 2, RoundingMode::HalfUp) : null,
            'phases' => $phases,
            'phase_percentages' => array_map(fn ($amount) => $spent->isZero() ? '0.00' :
                (string) BigDecimal::of($amount)->multipliedBy(100)->dividedBy($spent, 2, RoundingMode::HalfUp), $phases),
        ];
    }
}
