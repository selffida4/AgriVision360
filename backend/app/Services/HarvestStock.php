<?php

namespace App\Services;

use App\Models\CropCycle;
use App\Models\Harvest;
use Brick\Math\BigDecimal;

class HarvestStock
{
    public function cycle(int $cycle): array
    {
        $kg = Harvest::where('crop_cycle_id', $cycle)->sum('quantity_kg');
        return $this->balance((string) $kg);
    }

    public function balance(string $harvested): array
    {
        $kg = BigDecimal::of($harvested)->toScale(3);
        return [
            'harvested_kg' => (string) $kg,
            'remaining_kg' => (string) $kg,
            'remaining_maund' => (string) $kg->dividedBy(40, 6)->strippedOfTrailingZeros(),
            'loss_kg' => null, 'sold_kg' => null, 'reserved_kg' => null,
        ];
    }

    public static function editable(CropCycle $cycle): bool
    {
        return ! in_array($cycle->status, ['completed', 'archived'], true);
    }
}
