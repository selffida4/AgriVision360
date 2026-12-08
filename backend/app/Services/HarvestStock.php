<?php

namespace App\Services;

use App\Models\CropCycle;
use App\Models\Harvest;
use Brick\Math\BigDecimal;

class HarvestStock
{
    public function cycle(int $cycle): array
    {
        $batches = Harvest::where('crop_cycle_id', $cycle)->withSum(['losses as lost_kg' => fn ($q) => $q->whereNull('reversed_at')], 'quantity_kg');
        $totals = \Illuminate\Support\Facades\DB::query()->fromSub($batches, 'batches')
            ->selectRaw('SUM(quantity_kg) AS harvested, SUM(lost_kg) AS lost')->first();
        return $this->balance($totals->harvested ?? '0', $totals->lost ?? '0');
    }

    public function batch(Harvest $batch): array
    {
        $loss = array_key_exists('lost_kg', $batch->getAttributes())
            ? $batch->lost_kg : $batch->losses()->whereNull('reversed_at')->sum('quantity_kg');
        return $this->balance($batch->quantity_kg, (string) ($loss ?? 0));
    }

    private function balance(string $harvested, string $loss): array
    {
        $kg = BigDecimal::of($harvested)->toScale(3);
        $lost = BigDecimal::of($loss)->toScale(3);
        $remaining = $kg->minus($lost);
        return [
            'harvested_kg' => (string) $kg,
            'remaining_kg' => (string) $remaining,
            'remaining_maund' => (string) $remaining->dividedBy(40, 6)->strippedOfTrailingZeros(),
            'loss_kg' => (string) $lost, 'sold_kg' => null, 'reserved_kg' => null,
        ];
    }

    public static function editable(CropCycle $cycle): bool
    {
        return ! in_array($cycle->status, ['completed', 'archived'], true);
    }
}
