<?php

namespace App\Services;

use App\Models\CropCycle;
use App\Models\Harvest;
use Brick\Math\BigDecimal;
use Illuminate\Support\Facades\DB;

class HarvestStock
{
    public function quantities()
    {
        return DB::table('harvests as h')->select('h.id', 'h.crop_cycle_id', 'h.quantity_kg')
            ->selectSub(DB::table('sale_harvest_allocations')->selectRaw('COALESCE(SUM(quantity_kg),0)')->whereColumn('harvest_id','h.id'),'sold')
            ->selectSub(DB::table('harvest_losses')->selectRaw('COALESCE(SUM(quantity_kg),0)')->whereColumn('harvest_id', 'h.id')->whereNull('reversed_at'), 'lost')
            ->selectSub(DB::table('crop_offers as o')->join('listings as l', 'l.id', '=', 'o.listing_id')
                ->selectRaw('COALESCE(SUM(o.quantity_kg),0)')->whereColumn('l.harvest_id', 'h.id')->where('o.status', 'accepted')->where('o.source', 'in_app'), 'reserved');
    }

    public function availableIds()
    {
        return DB::query()->fromSub($this->quantities(), 'q')->whereRaw('quantity_kg > lost + reserved + sold')->select('id');
    }

    public function cycle(int $cycle): array
    {
        $totals = DB::query()->fromSub($this->quantities()->where('h.crop_cycle_id', $cycle), 'q')->selectRaw('SUM(quantity_kg) harvested, SUM(lost) lost, SUM(reserved) reserved, SUM(sold) sold')->first();

        return $this->balance($totals->harvested ?? '0', $totals->lost ?? '0', $totals->reserved ?? '0',$totals->sold??'0');
    }

    public function batch(Harvest $batch): array
    {
        $q = $this->quantities()->where('h.id', $batch->id)->firstOrFail();

        return $this->balance($q->quantity_kg, $q->lost, $q->reserved,$q->sold);
    }

    public function balance(string $harvested, string $loss, string $reserved,string $sold): array
    {
        $kg = BigDecimal::of($harvested)->toScale(3);
        $lost = BigDecimal::of($loss)->toScale(3);
        $reservedKg = BigDecimal::of($reserved)->toScale(3);
        $soldKg=BigDecimal::of($sold)->toScale(3);
        $remaining = $kg->minus($lost)->minus($reservedKg)->minus($soldKg);

        return [
            'harvested_kg' => (string) $kg,
            'remaining_kg' => (string) $remaining,
            'remaining_maund' => (string) $remaining->dividedBy(40, 6)->strippedOfTrailingZeros(),
            'loss_kg' => (string) $lost, 'sold_kg' => (string)$soldKg, 'reserved_kg' => (string) $reservedKg,
        ];
    }

    public static function editable(CropCycle $cycle): bool
    {
        return ! in_array($cycle->status, ['completed', 'archived'], true);
    }
}
