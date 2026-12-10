<?php

namespace App\Services;

use App\Models\CropCycle;
use App\Models\Expense;
use App\Models\Farm;
use App\Models\Harvest;
use App\Models\Listing;
use App\Models\User;
use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class SaleLedger
{
    public function __construct(private CropPlanning $units, private HarvestStock $stock, private CropBudget $budget) {}

    public function cycle(User $actor, int $id)
    {
        abort_unless($actor->role === User::FARMER, 403);

        return DB::table('crop_cycles as c')->join('fields as f', 'f.id', '=', 'c.field_id')->join('farms as a', 'a.id', '=', 'f.farm_id')
            ->where('a.user_id', $actor->id)->where('c.id', $id)->firstOrFail(['c.id', 'c.crop', 'c.status', 'f.id as field_id', 'a.id as farm_id', 'a.archived_at as farm_archived', 'f.archived_at as field_archived']);
    }

    public function lockCycle(User $actor, int $id): void
    {
        $path = $this->cycle($actor, $id);
        $farm = Farm::whereKey($path->farm_id)->lockForUpdate()->firstOrFail();
        $field = $farm->fields()->lockForUpdate()->findOrFail($path->field_id);
        $cycle = $field->cycles()->lockForUpdate()->findOrFail($id);
        abort_if($farm->archived_at || $field->archived_at || ! HarvestStock::editable($cycle), 409);
    }

    public function gross(string $kg, string $price, string $basis): BigDecimal
    {
        $value = BigDecimal::of($kg)->multipliedBy($price);

        return $basis === 'per_maund' ? $value->dividedByExact(40) : $value;
    }

    public static function money($n): string
    {
        return (string) BigDecimal::of($n)->toScale(2, RoundingMode::HalfUp);
    }

    public function options(User $actor, int $cycle, ?int $correcting = null): array
    {
        $path = $this->cycle($actor, $cycle);
        if ($correcting !== null) {
            DB::table('sales')->where('id', $correcting)->where('farmer_id', $actor->id)->where('crop_cycle_id', $cycle)->firstOrFail();
        }
        $batches = $this->stock->quantities()->where('h.crop_cycle_id', $cycle)->orderBy('h.id')->get()->map(fn ($r) => ['id' => $r->id] + $this->stock->balance($r->quantity_kg, $r->lost, $r->reserved, $r->sold));
        if ($correcting !== null) {
            $prior = DB::table('sale_harvest_allocations')->where('sale_id', $correcting)->pluck('quantity_kg', 'harvest_id');
            $batches = $batches->map(function ($row) use ($prior) {
                $row['allocation_limit_kg'] = (string) BigDecimal::of($row['remaining_kg'])->plus($prior[$row['id']] ?? '0');

                return $row;
            });
        }
        $links = DB::table('listings as l')->join('harvests as h', 'h.id', '=', 'l.harvest_id')->where('h.crop_cycle_id', $cycle)->where('l.user_id', $actor->id);
        $offers = (clone $links)->join('crop_offers as o', 'o.listing_id', '=', 'l.id')->where('o.status', 'accepted')->where('o.source', 'in_app')->get(['o.id', 'o.listing_id', 'l.harvest_id', 'o.quantity_kg']);
        $used = DB::table('sale_expense_allocations as a')->join('sales as s', 's.id', '=', 'a.sale_id')->where('s.crop_cycle_id', $cycle)->when($correcting, fn ($q) => $q->where('s.id', '!=', $correcting))->groupBy('a.expense_id')
            ->selectRaw('a.expense_id,SUM(a.amount_pkr) applied')->pluck('applied', 'expense_id');
        $costs = $this->budget->items($cycle)->where('expenses.phase', 'selling')->whereIn('expenses.status', ['actual', 'estimated'])->orderBy('expenses.id')->get()->map(fn ($r) => ['id' => $r->id, 'category' => $r->category, 'status' => $r->status, 'cap_pkr' => (string) $r->crop_amount_pkr,
            'available_pkr' => self::money(BigDecimal::of($r->crop_amount_pkr)->minus($used[$r->id] ?? '0'))]);

        return ['crop' => $path->crop, 'editable' => ! $path->farm_archived && ! $path->field_archived && ! in_array($path->status, ['completed', 'archived'], true), 'batches' => $batches, 'offers' => $offers, 'listings' => $links->orderBy('l.id')->get(['l.id', 'l.title']), 'costs' => $costs];
    }

    public function detail(User $actor, int $id): array
    {
        $sale = DB::table('sales')->where('farmer_id', $actor->id)->where('id', $id)->firstOrFail();

        return $this->project($sale, $id);
    }

    private function project(object $sale, int $id): array
    {
        $costs = DB::table('sale_expense_allocations as a')->join('expenses as e', 'e.id', '=', 'a.expense_id')->where('a.sale_id', $id)->get(['a.expense_id', 'a.amount_pkr', 'e.category']);
        $total = BigDecimal::zero();
        foreach ($costs as $row) {
            $total = $total->plus($row->amount_pkr);
        }
        $data = (array) $sale;
        unset($data['receipt'],$data['submission_hash'],$data['submission_key'],$data['farmer_id']);
        $data['gross_pkr'] = self::money($sale->gross_pkr);
        $data['costs_complete'] = (bool) $sale->costs_complete;
        $data['allocated_pkr'] = self::money($total);
        $data['net_pkr'] = self::money(BigDecimal::of($sale->gross_pkr)->minus($total));
        $data['batches'] = DB::table('sale_harvest_allocations')->where('sale_id', $id)->orderBy('harvest_id')->get(['harvest_id', 'quantity', 'unit', 'quantity_kg']);
        $data['crop'] = CropCycle::whereKey($sale->crop_cycle_id)->value('crop');
        $data['costs'] = $costs;
        $ids = json_decode($sale->identified_expenses ?? '[]', true, 512, JSON_THROW_ON_ERROR);
        $data['identified_expenses'] = DB::table('expenses')->whereIn('id', $ids)->get(['id', 'category', 'status', 'amount_pkr'])->map(function ($e) use ($costs) {
            $e->resolved = $e->status === 'not_incurred' || ($e->status === 'actual' && $costs->contains('expense_id', $e->id));

            return $e;
        });
        $path = $this->cycle(User::findOrFail($sale->farmer_id), $sale->crop_cycle_id);
        $data['editable'] = ! $path->farm_archived && ! $path->field_archived && ! in_array($path->status, ['completed', 'archived'], true);

        return $data;
    }

    public function record(User $actor, int $cycle, array $v, ?int $correction = null): array
    {
        if (DB::getDriverName() === 'mysql' && DB::transactionLevel() === 0) {
            DB::statement('SET TRANSACTION ISOLATION LEVEL READ COMMITTED');
        }

        return DB::transaction(function () use ($actor, $cycle, $v, $correction) {
            User::whereKey($actor->id)->lockForUpdate()->firstOrFail();
            $canonical = $v;
            foreach (['batches', 'costs'] as $group) {
                foreach ($canonical[$group] as &$row) {
                    ksort($row);
                }
                unset($row);
            }
            ksort($canonical);
            $hash = hash('sha256', json_encode([$cycle, $canonical], JSON_THROW_ON_ERROR));
            $existing = $correction === null ? DB::table('sales')->where('farmer_id', $actor->id)->where('submission_key', $v['submission_key'])->lockForUpdate()->first() : null;
            if ($existing) {
                abort_unless(hash_equals($existing->submission_hash, $hash), 409);

                return [json_decode($existing->receipt, true, 512, JSON_THROW_ON_ERROR), false];
            }
            $this->lockCycle($actor, $cycle);
            $oldBatches = collect();
            $oldCosts = collect();
            $before = null;
            if ($correction !== null) {
                $sale = DB::table('sales')->where('farmer_id', $actor->id)->where('crop_cycle_id', $cycle)->where('id', $correction)->lockForUpdate()->firstOrFail();
                abort_unless($sale->version == (int) $v['version'], 409);
                $before = $this->project($sale, $correction);
                if (! array_key_exists('missing_costs', $v)) {
                    $v['missing_costs'] = $sale->missing_costs;
                }
                if (! array_key_exists('identified_expenses', $v)) {
                    $v['identified_expenses'] = json_decode($sale->identified_expenses ?? '[]', true);
                }
                $oldBatches = $before['batches']->pluck('quantity_kg', 'harvest_id');
                $oldCosts = $before['costs']->pluck('amount_pkr', 'expense_id');
                $v['offer_id'] = $sale->offer_id;
                $v['listing_id'] = $sale->listing_id;
            }
            $kg = $this->units->kilograms($v['quantity'], $v['unit'], 'quantity');
            $offer = isset($v['offer_id']) ? DB::table('crop_offers')->find($v['offer_id']) : null;
            if (isset($v['offer_id']) && ! $offer) {
                $this->invalid('offer_id');
            }
            $lid = $offer->listing_id ?? $v['listing_id'] ?? null;
            $listing = $lid ? Listing::where('user_id', $actor->id)->where('category', 'crop')->find($lid) : null;
            if ($lid && (! $listing || (isset($v['listing_id']) && $v['listing_id'] != $lid))) {
                $this->invalid('listing_id');
            }
            $ids = [...$oldBatches->keys()->all(), ...array_column($v['batches'], 'harvest_id')];
            if ($listing) {
                $ids[] = $listing->harvest_id;
            }
            $batches = Harvest::where('crop_cycle_id', $cycle)->whereIn('id', $ids)->orderBy('id')->lockForUpdate()->get()->keyBy('id');
            if ($listing && ! $batches->has($listing->harvest_id)) {
                $this->invalid('listing_id');
            }
            if ($offer) {
                $offer = DB::table('crop_offers')->where('id', $offer->id)->lockForUpdate()->firstOrFail();
                abort_unless($offer->status === ($correction === null ? 'accepted' : 'completed') && $offer->source === 'in_app', 409);
                if (BigDecimal::of($kg)->isGreaterThan($offer->quantity_kg)) {
                    $this->invalid('quantity');
                }
            }
            $sum = BigDecimal::zero();
            $rows = [];
            foreach ($v['batches'] as $i => $line) {
                $batch = $batches->get($line['harvest_id']);
                if (! $batch) {
                    $this->invalid("batches.$i.harvest_id");
                }
                $n = $this->units->kilograms($line['quantity'], $line['unit'], "batches.$i.quantity");
                $available = BigDecimal::of($this->stock->batch($batch)['remaining_kg'])->plus($oldBatches[$batch->id] ?? '0');
                if ($correction === null && $offer && $listing->harvest_id == $batch->id) {
                    $available = $available->plus($offer->quantity_kg);
                }
                if ($available->isLessThan($n)) {
                    $this->invalid("batches.$i.quantity");
                }
                $sum = $sum->plus($n);
                $rows[] = $line + ['quantity_kg' => $n];
            }
            if (! $sum->isEqualTo($kg)) {
                $this->invalid('batches');
            }
            $at = now();
            $identified = array_values(array_map('intval', $v['identified_expenses'] ?? []));
            if ($identified && $this->budget->items($cycle)->whereIn('expenses.id', $identified)->where('expenses.phase', 'selling')->count() !== count($identified)) {
                $this->invalid('identified_expenses');
            }
            sort($identified);
            $values = [
                'sale_date' => $v['sale_date'], 'buyer' => $v['buyer'], 'quantity' => $v['quantity'], 'unit' => $v['unit'], 'quantity_kg' => $kg, 'price_pkr' => $v['price_pkr'], 'price_basis' => $v['price_basis'],
                'gross_pkr' => (string) $this->gross($kg, $v['price_pkr'], $v['price_basis']), 'missing_costs' => $v['missing_costs'] ?? null, 'identified_expenses' => json_encode($identified), 'updated_at' => $at];
            if ($correction === null) {
                $id = DB::table('sales')->insertGetId($values + ['farmer_id' => $actor->id, 'crop_cycle_id' => $cycle, 'offer_id' => $offer->id ?? null, 'listing_id' => $lid, 'costs_complete' => false, 'submission_key' => $v['submission_key'], 'submission_hash' => $hash, 'created_at' => $at]);
            } else {
                $id = $correction;
                $newCosts = [];
                foreach ($v['costs'] as $line) {
                    $newCosts[$line['expense_id']] = self::money($line['amount_pkr']);
                }
                $changed = ! BigDecimal::of($sale->quantity_kg)->isEqualTo($kg) || ! BigDecimal::of($sale->price_pkr)->isEqualTo($v['price_pkr']) || $sale->price_basis !== $v['price_basis']
                    || $oldCosts->all() != $newCosts || $sale->missing_costs !== $values['missing_costs'] || json_decode($sale->identified_expenses ?? '[]', true) !== $identified;
                if ($changed) {
                    $values += ['costs_complete' => false, 'costs_confirmed_at' => null, 'costs_confirmed_by' => null];
                }
                DB::table('sales')->where('id', $id)->update($values + ['version' => $sale->version + 1]);
                DB::table('sale_harvest_allocations')->where('sale_id', $id)->delete();
                DB::table('sale_expense_allocations')->where('sale_id', $id)->delete();
                Expense::whereIn('id', $oldCosts->keys()->diff(array_keys($newCosts)))->increment('version');
            }
            foreach ($rows as $row) {
                DB::table('sale_harvest_allocations')->insert(['sale_id' => $id] + $row);
            }
            foreach ($v['costs'] as $i => $line) {
                app(SaleCosts::class)->assign($id, $cycle, $line['expense_id'], $line['amount_pkr'], "costs.$i.amount_pkr");
                Expense::whereKey($line['expense_id'])->increment('version');
            }
            if ($offer && $correction === null) {
                DB::table('crop_offers')->where('id', $offer->id)->update(['status' => 'completed', 'updated_at' => $at]);
                DB::table('crop_offer_history')->insert(['offer_id' => $offer->id, 'actor_id' => $actor->id, 'status' => 'completed', 'created_at' => $at]);
                foreach ([$actor->id, $offer->provider_id] as $recipient) {
                    DB::table('market_notifications')->insert(['recipient_id' => $recipient, 'event' => 'offer_completed', 'target_type' => 'offer', 'target_id' => $offer->id, 'created_at' => $at]);
                }
            }
            $receipt = $this->detail($actor, $id);
            if ($correction !== null) {
                $this->audit($actor, $id, 'corrected', $v['reason'], $before, $receipt);

                return [$receipt, false];
            }
            if ($v['costs_complete']) {
                $receipt = $this->confirmLocked($actor, $receipt);
            }
            DB::table('sales')->where('id', $id)->update(['receipt' => json_encode($receipt, JSON_THROW_ON_ERROR)]);

            return [$receipt, true];
        }, 3);
    }

    private function audit(User $actor, int $id, string $action, string $reason, array $before, array $after): void
    {
        DB::table('sale_audits')->insert(['sale_id' => $id, 'actor_id' => $actor->id, 'action' => $action, 'reason' => $reason, 'before_values' => json_encode($before, JSON_THROW_ON_ERROR), 'after_values' => json_encode($after, JSON_THROW_ON_ERROR), 'created_at' => now()]);
    }

    public function confirm(User $actor, int $id, int $version): array
    {
        return DB::transaction(function () use ($actor, $id, $version) {
            User::whereKey($actor->id)->lockForUpdate()->firstOrFail();
            $sale = DB::table('sales')->where('farmer_id', $actor->id)->where('id', $id)->lockForUpdate()->firstOrFail();
            $this->lockCycle($actor, $sale->crop_cycle_id);
            abort_unless($sale->version === $version, 409);
            $before = $this->project($sale, $id);

            return $sale->costs_complete ? $before : $this->confirmLocked($actor, $before);
        }, 3);
    }

    private function confirmLocked(User $actor, array $before): array
    {
        if (filled($before['missing_costs']) || $before['identified_expenses']->contains('resolved', false)) {
            $this->invalid('costs_complete');
        }
        $id = $before['id'];
        DB::table('sales')->where('id', $id)->update(['costs_complete' => true, 'costs_confirmed_at' => now(), 'costs_confirmed_by' => $actor->id, 'version' => $before['version'] + 1, 'updated_at' => now()]);
        $after = $this->detail($actor, $id);
        $this->audit($actor, $id, 'costs_confirmed', 'Farmer confirmed all applicable actual selling costs.', $before, $after);

        return $after;
    }

    private function invalid(string $field): never
    {
        throw ValidationException::withMessages([$field => 'Review the selected record, quantity and available balance.']);
    }
}
