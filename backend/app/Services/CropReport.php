<?php

namespace App\Services;

use App\Models\CropCycle;
use App\Models\Expense;
use App\Models\User;
use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use Illuminate\Support\Facades\DB;

class CropReport
{
    public function __construct(private CropBudget $budget, private HarvestStock $stock) {}

    public function owned(User $owner)
    {
        abort_unless($owner->role === User::FARMER, 403);

        return CropCycle::join('fields as f', 'f.id', '=', 'crop_cycles.field_id')->join('farms as a', 'a.id', '=', 'f.farm_id')
            ->where('a.user_id', $owner->id)->select(['crop_cycles.*', 'a.id as farm_id', 'a.name as farm', 'f.name as field', 'a.archived_at as farm_archived', 'f.archived_at as field_archived']);
    }

    public function cycle(CropCycle $crop): array
    {
        $id = $crop->id;
        $budget = $this->budget->summary($crop);
        $stock = $this->stock->cycle($id);
        $sales = DB::table('sales')->where('crop_cycle_id', $id);
        $revenue = BigDecimal::of((string) (clone $sales)->sum('gross_pkr'));
        $allocated = DB::table('sale_expense_allocations')->whereIn('sale_id', (clone $sales)->select('id'))->sum('amount_pkr');
        $estimates = $this->budget->items($id)->where('status', 'estimated')->where(fn ($q) => $q->where('is_shared', false)->orWhereNotNull('s.id'))->get()
            ->map(fn ($e) => ['id' => $e->id, 'version' => $e->version, 'original_pkr' => $e->amount_pkr, 'shared' => (bool) $e->is_shared, 'amount_pkr' => SaleLedger::money($e->crop_amount_pkr), 'category' => $e->category])->values();
        $result = $revenue->minus($budget['spent_pkr']);
        $harvestCount = DB::table('harvests')->where('crop_cycle_id', $id)->count();
        $variance = null;
        if ($crop->harvesting_complete && $harvestCount > 0 && $crop->expected_kg !== null && in_array($crop->quantity_unit, ['kg', 'maund'], true)) {
            $delta = BigDecimal::of($stock['harvested_kg'])->minus($crop->expected_kg);
            $variance = ['expected_kg' => (string) $crop->expected_kg, 'actual_kg' => $stock['harvested_kg'], 'difference_kg' => (string) $delta, 'difference_maund' => (string) $delta->dividedByExact(40)->strippedOfTrailingZeros()];
        }
        $shared = DB::table('expenses as e')->where('crop_cycle_id', $id)->where('is_shared', true)->where('status', '!=', 'not_incurred')
            ->select(['e.id', 'e.amount_pkr', 'e.status'])->selectSub(DB::table('expense_crop_shares')->selectRaw('COALESCE(SUM(amount_pkr),0)')->whereColumn('expense_id', 'e.id'), 'assigned')->get()
            ->map(fn ($e) => ['expense_id' => $e->id, 'original_pkr' => $e->amount_pkr, 'status' => $e->status, 'unallocated_pkr' => SaleLedger::money(BigDecimal::of($e->amount_pkr)->minus($e->assigned))]);

        return ['id' => $id, 'crop' => $crop->crop, 'season' => $crop->season, 'farm' => $crop->farm, 'field' => $crop->field, 'status' => $crop->status,
            'harvesting_complete' => (bool) $crop->harvesting_complete, 'budget' => $budget, 'stock' => $stock, 'harvest_count' => $harvestCount, 'harvest_variance' => $variance,
            'sale_count' => (clone $sales)->count(), 'incomplete_sales' => (clone $sales)->where('costs_complete', false)->pluck('id'),
            'estimates' => $estimates, 'shared' => $shared, 'revenue_pkr' => SaleLedger::money($revenue), 'allocated_selling_pkr' => SaleLedger::money($allocated),
            'sale_net_pkr' => SaleLedger::money($revenue->minus($allocated)), 'result_pkr' => SaleLedger::money($result),
            'final' => in_array($crop->status, ['completed', 'archived'], true),
            'unsold_kg' => (string) BigDecimal::of($stock['remaining_kg'])->plus($stock['reserved_kg']),
            'revenue_exact' => (string) $revenue];
    }

    public function season(User $owner, string $season): array
    {
        $cycles = $this->owned($owner)->where('season', $season)->orderBy('crop_cycles.id')->get();
        abort_if($cycles->isEmpty(), 404);
        $ids = $cycles->pluck('id');
        $direct = DB::table('expenses')->whereIn('crop_cycle_id', $ids)->where('is_shared', false)->select('status', 'phase', 'amount_pkr');
        $shares = DB::table('expense_crop_shares as s')->join('expenses as e', 'e.id', '=', 's.expense_id')->whereIn('s.crop_cycle_id', $ids)->select('e.status', 'e.phase', 's.amount_pkr');
        $amounts = DB::query()->fromSub($direct->unionAll($shares), 'attributed')->selectRaw('status,phase,SUM(amount_pkr) amount,COUNT(*) entries')->groupBy('status', 'phase')->get();
        $phases = array_fill_keys(Expense::PHASES, '0.00');
        $spent = BigDecimal::zero();
        $estimate = BigDecimal::zero();
        $actualCount = 0;
        foreach ($amounts as $row) {
            if ($row->status === 'actual') {
                $phases[$row->phase] = SaleLedger::money($row->amount);
                $spent = $spent->plus($row->amount);
                $actualCount += $row->entries;
            } elseif ($row->status === 'estimated') {
                $estimate = $estimate->plus($row->amount);
            }
        }
        $missing = $cycles->whereNull('budget_pkr')->count();
        $planned = BigDecimal::zero();
        foreach ($cycles as $cycle) {
            $planned = $planned->plus($cycle->budget_pkr ?? '0');
        }
        $remaining = $planned->minus($spent);
        $budget = ['planned_pkr' => $missing ? null : SaleLedger::money($planned), 'missing_plans' => $missing, 'actual_count' => $actualCount, 'spent_pkr' => SaleLedger::money($spent),
            'remaining_pkr' => $missing ? null : SaleLedger::money($remaining), 'overrun_pkr' => $missing ? null : SaleLedger::money($remaining->isNegative() ? $remaining->negated() : '0'),
            'utilization_pct' => ! $missing && $planned->isPositive() ? (string) $spent->multipliedBy(100)->dividedBy($planned, 2, RoundingMode::HalfUp) : null, 'phases' => $phases];
        $q = DB::query()->fromSub($this->stock->quantities()->whereIn('h.crop_cycle_id', $ids), 'q')
            ->selectRaw('COUNT(*) n, SUM(quantity_kg) harvested,SUM(lost) lost,SUM(sold) sold,SUM(reserved) reserved')->first();
        $stock = $this->stock->balance($q->harvested ?? '0', $q->lost ?? '0', $q->reserved ?? '0', $q->sold ?? '0');
        $sales = DB::table('sales')->whereIn('crop_cycle_id', $ids);
        $revenue = BigDecimal::of((string) (clone $sales)->sum('gross_pkr'));
        $allocated = DB::table('sale_expense_allocations')->whereIn('sale_id', (clone $sales)->select('id'))->sum('amount_pkr');
        $shared = DB::table('expenses as e')->whereIn('crop_cycle_id', $ids)->where('is_shared', true)->where('status', '!=', 'not_incurred')->select(['e.id', 'e.amount_pkr', 'e.status'])
            ->selectSub(DB::table('expense_crop_shares')->selectRaw('COALESCE(SUM(amount_pkr),0)')->whereColumn('expense_id', 'e.id'), 'assigned')->get()
            ->map(fn ($e) => ['expense_id' => $e->id, 'original_pkr' => $e->amount_pkr, 'status' => $e->status, 'unallocated_pkr' => SaleLedger::money(BigDecimal::of($e->amount_pkr)->minus($e->assigned))]);

        return ['season' => $season, 'cycles' => $cycles->map(fn ($c) => $c->only(['id', 'crop', 'status'])), 'budget' => $budget, 'stock' => $stock, 'harvest_count' => $q->n,
            'estimated_pkr' => SaleLedger::money($estimate), 'sale_count' => (clone $sales)->count(), 'incomplete_sales' => (clone $sales)->where('costs_complete', false)->pluck('id'),
            'shared' => $shared, 'revenue_pkr' => SaleLedger::money($revenue), 'allocated_selling_pkr' => SaleLedger::money($allocated), 'sale_net_pkr' => SaleLedger::money($revenue->minus($allocated)),
            'result_pkr' => SaleLedger::money($revenue->minus($spent)), 'final' => false, 'unsold_kg' => (string) BigDecimal::of($stock['remaining_kg'])->plus($stock['reserved_kg'])];
    }

    public function readiness(CropCycle $crop): array
    {
        $report = $this->cycle($crop);
        $listings = DB::table('listings as l')->join('harvests as h', 'h.id', '=', 'l.harvest_id')->where('h.crop_cycle_id', $crop->id);

        $ready = ['report' => $report, 'archived' => (bool) ($crop->field_archived || $crop->farm_archived || $crop->status === 'archived'),
            'active_listings' => (clone $listings)->whereIn('l.status', ['active', 'partially_available', 'unavailable'])->where('l.expires_at', '>', now())->pluck('l.id'),
            'accepted_offers' => DB::table('crop_offers')->where('status', 'accepted')->whereIn('listing_id', $listings->select('l.id'))->pluck('id')];
        $ready['missing_cost_sales'] = DB::table('sales')->where('crop_cycle_id', $crop->id)->whereNotNull('missing_costs')->where('missing_costs', '!=', '')->pluck('id');
        $ready['can_close'] = ! $ready['archived'] && $crop->status === 'harvested' && $report['harvesting_complete'] && $ready['active_listings']->isEmpty() && $ready['accepted_offers']->isEmpty() && $report['estimates']->isEmpty() && $report['incomplete_sales']->isEmpty() && $ready['missing_cost_sales']->isEmpty();
        $last = DB::table('crop_decisions')->where('crop_cycle_id', $crop->id)->whereIn('action', ['close', 'reopen'])->max('id');
        $ready['revision'] = hash('sha256', json_encode([$last, $ready], JSON_THROW_ON_ERROR));

        return $ready;
    }
}
