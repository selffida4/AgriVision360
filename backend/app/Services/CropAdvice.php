<?php

namespace App\Services;

use App\Models\User;
use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

class CropAdvice
{
    public function __construct(private CropReport $reports) {}

    public function current(User $actor, string $today): array
    {
        $cycles = $this->reports->owned($actor)->whereNull('a.archived_at')->whereNull('f.archived_at')->whereNotIn('crop_cycles.status', ['completed', 'archived'])->orderBy('crop_cycles.id')->get();
        $dismissed = DB::table('recommendation_dismissals')->where('user_id', $actor->id)->pluck('facts_hash', 'identity');
        $cards = [];
        $add = function ($c, string $rule, string $source, string $action, array $facts) use (&$cards, $dismissed) {
            $identity = "$rule:$c->id:$source";
            $hash = hash('sha256', json_encode($facts, JSON_THROW_ON_ERROR));
            if (($dismissed[$identity] ?? null) === $hash) {
                return;
            }
            $cards[] = ['identity' => $identity, 'facts_hash' => $hash, 'rule' => $rule, 'crop' => $c->crop, 'cycle_id' => $c->id, 'action' => $action, 'facts' => $facts];
        };
        $end = CarbonImmutable::parse($today, 'UTC')->addDays(7)->toDateString();
        $activity = DB::table('activities')->whereIn('crop_cycle_id', $cycles->pluck('id'))->whereIn('status', ['scheduled', 'postponed'])->where('planned_date', '<=', $end)->orderBy('id')->get()->groupBy('crop_cycle_id');
        $ids = $cycles->pluck('id');
        $direct = DB::table('expenses')->whereIn('crop_cycle_id', $ids)->where('is_shared', false)->select('crop_cycle_id', 'status', 'id', 'amount_pkr');
        $shares = DB::table('expense_crop_shares as s')->join('expenses as e', 'e.id', '=', 's.expense_id')->whereIn('s.crop_cycle_id', $ids)->select('s.crop_cycle_id', 'e.status', 'e.id', 's.amount_pkr');
        $ledger = DB::query()->fromSub($direct->unionAll($shares), 'items');
        $actual = (clone $ledger)->where('status', 'actual')->groupBy('crop_cycle_id')->selectRaw('crop_cycle_id,SUM(amount_pkr) total')->pluck('total', 'crop_cycle_id');
        $estimates = (clone $ledger)->where('status', 'estimated')->orderBy('id')->get()->groupBy('crop_cycle_id');
        $sales = DB::table('sales')->whereIn('crop_cycle_id', $ids)->where('costs_complete', false)->orderBy('id')->get(['id', 'crop_cycle_id', 'missing_costs', 'identified_expenses'])->groupBy('crop_cycle_id');
        $harvests = DB::table('harvests')->whereIn('crop_cycle_id', $ids)->orderBy('id')->get(['id', 'crop_cycle_id', 'quantity_kg'])->groupBy('crop_cycle_id');
        $sources = (clone $ledger)->where('status', 'actual')->orderBy('id')->get()->groupBy('crop_cycle_id');
        $now = now();
        $proposals = DB::table('crop_offers as o')->join('listings as l', 'l.id', '=', 'o.listing_id')->join('harvests as h', 'h.id', '=', 'l.harvest_id')
            ->whereIn('h.crop_cycle_id', $ids)->where('l.user_id', $actor->id)->whereIn('l.status', ['active', 'partially_available', 'unavailable', 'paused'])
            ->where('l.expires_at', '>', $now)->where('o.status', 'proposed')->where('o.expires_at', '>', $now)->orderBy('o.id')
            ->get(['o.id', 'h.crop_cycle_id', 'o.listing_id', 'o.source', 'o.quantity', 'o.unit', 'o.quantity_kg', 'o.price_pkr', 'o.price_basis', 'o.estimated_costs'])->groupBy('crop_cycle_id');
        foreach ($cycles as $c) {
            foreach ($activity->get($c->id, []) as $a) {
                if ($a->planned_date < $today) {
                    $add($c, 'A', "activity-$a->id", "/activities/$a->id", ['activity_id' => $a->id, 'type' => $a->type, 'planned_date' => $a->planned_date]);
                }
            }
            $spent = BigDecimal::of($actual[$c->id] ?? '0.00');
            $path = "/farm/$c->farm_id/fields/$c->field_id/cycles/$c->id";
            if (! $c->harvesting_complete && $c->expected_harvest_date !== null && $c->expected_harvest_date >= $today && $c->expected_harvest_date <= $end) {
                $tasks = collect($activity->get($c->id, []))->where('planned_date', '<=', $c->expected_harvest_date)->map(fn ($a) => ['id' => $a->id, 'type' => $a->type, 'date' => $a->planned_date])->values();
                if ($tasks->isNotEmpty()) {
                    $add($c, 'C', 'harvest-window', "$path/calendar", ['expected_date' => $c->expected_harvest_date, 'activities' => $tasks]);
                }
            }
            foreach (collect($proposals->get($c->id, []))->groupBy('listing_id') as $listing => $offers) {
                if ($offers->count() < 2) {
                    continue;
                }
                $comparison = app(OfferComparison::class)->calculate($offers);
                $add($c, 'E', "listing-$listing", "/marketplace/listing/$listing/compare", ['listing_id' => $listing, 'ranked' => array_column($comparison['complete'], 'id'), 'unranked' => array_column($comparison['incomplete'], 'id'),
                    'terms' => $offers->map(fn ($o) => [$o->id, $o->source, $o->quantity_kg, $o->price_pkr, $o->price_basis, json_decode($o->estimated_costs ?? '{}', true)])->values()]);
            }
            if ($c->harvesting_complete && $c->expected_kg !== null && in_array($c->quantity_unit, ['kg', 'maund'], true) && $harvests->has($c->id)) {
                $batches = $harvests[$c->id];
                $sum = BigDecimal::zero();
                foreach ($batches as $batch) {
                    $sum = $sum->plus($batch->quantity_kg);
                }
                $this->variance($add, $c, 'harvest', $c->expected_kg, $sum, 'kg', $batches->pluck('id')->all());
            }
            if ($c->budget_pkr !== null && $actual->has($c->id)) {
                $this->variance($add, $c, 'expenses', $c->budget_pkr, $spent, 'PKR', collect($sources->get($c->id, []))->pluck('id')->all());
            }
            if ($c->budget_pkr !== null && $spent->isGreaterThan($c->budget_pkr)) {
                $add($c, 'B', 'budget', "$path/expenses", ['planned_pkr' => $c->budget_pkr, 'actual_pkr' => (string) $spent, 'overrun_pkr' => SaleLedger::money($spent->minus($c->budget_pkr)), 'expense_ids' => collect($sources->get($c->id, []))->pluck('id')->all()]);
            }
            foreach ($sales->get($c->id, []) as $s) {
                $add($c, 'D', "sale-$s->id", "/sales/$s->id", ['sale_id' => $s->id, 'missing' => 'sale_cost_confirmation', 'note' => $s->missing_costs, 'expense_ids' => json_decode($s->identified_expenses ?? '[]', true)]);
            }
            foreach ($estimates->get($c->id, []) as $e) {
                $add($c, 'D', "estimate-$e->id", "$path/expenses", ['expense_id' => $e->id, 'estimated_pkr' => $e->amount_pkr, 'missing' => 'actual_expense']);
            }
            if (! $harvests->has($c->id) && $c->harvesting_complete) {
                $add($c, 'D', 'harvest', "$path/harvests", ['missing' => 'recorded_harvest']);
            }
            if (! $actual->has($c->id) && ! $estimates->has($c->id)) {
                $add($c, 'D', 'expenses', "$path/expenses", ['missing' => 'recorded_expenses']);
            }
        }

        usort($cards, fn ($a, $b) => [$a['cycle_id'], $a['rule'], $a['identity']] <=> [$b['cycle_id'], $b['rule'], $b['identity']]);

        return $cards;
    }

    public function dismiss(User $actor, string $today, string $identity, string $hash): void
    {
        DB::transaction(function () use ($actor, $today, $identity, $hash) {
            User::whereKey($actor->id)->lockForUpdate()->firstOrFail();
            $q = DB::table('recommendation_dismissals')->where('user_id', $actor->id)->where('identity', $identity);
            if ($q->value('facts_hash') === $hash) {
                return;
            }
            $card = collect($this->current($actor, $today))->firstWhere('identity', $identity);
            abort_unless($card && hash_equals($card['facts_hash'], $hash), 409);
            DB::table('recommendation_dismissals')->updateOrInsert(['user_id' => $actor->id, 'identity' => $identity], ['facts_hash' => $hash, 'dismissed_at' => now()]);
        }, 3);
    }

    private function variance(callable $add, $cycle, string $source, string $expected, BigDecimal $actual, string $unit, array $ids): void
    {
        $delta = $actual->minus($expected);
        if ($delta->isZero()) {
            return;
        }
        $add($cycle, 'F', $source, "/crop-reports/$cycle->id/summary", ['measure' => $source, 'unit' => $unit, 'source_ids' => $ids, 'expected' => $expected, 'actual' => (string) $actual,
            'absolute' => (string) $delta->abs(), 'direction' => $delta->isNegative() ? 'below' : 'above',
            'percentage' => BigDecimal::of($expected)->isZero() ? null : (string) $delta->abs()->multipliedBy(100)->dividedBy($expected, 2, RoundingMode::HalfUp)]);
    }
}
