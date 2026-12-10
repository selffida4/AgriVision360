<?php

namespace App\Services;

use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;

class OfferComparison
{
    public const COSTS = ['transport', 'packaging', 'commission', 'loading_unloading', 'other'];

    public function calculate(iterable $offers): array
    {
        $complete = [];
        $incomplete = [];
        foreach ($offers as $offer) {
            $kg = BigDecimal::of($offer->quantity_kg);
            $maunds = $kg->dividedByExact(40);
            $price = BigDecimal::of($offer->price_pkr);
            $gross = match ($offer->price_basis) {
                'per_maund' => $price->multipliedBy($maunds),
                'per_kg' => $price->multipliedBy($kg),
            };
            $terms = json_decode($offer->estimated_costs ?? '{}', true, 512, JSON_THROW_ON_ERROR);
            $costs = [];
            $missing = [];
            $known = BigDecimal::zero();
            foreach (self::COSTS as $key) {
                $amount = $terms[$key] ?? null;
                if ($key === 'commission' && isset($terms['commission_pct'])) {
                    $amount = $gross->multipliedBy($terms['commission_pct'])->dividedByExact(100);
                }
                if ($amount === null) {
                    $missing[] = $key;
                    $costs[$key] = null;
                } else {
                    $known = $known->plus($amount);
                    $costs[$key] = $this->money(BigDecimal::of($amount));
                }
            }
            $net = $gross->minus($known);
            $row = ['id' => $offer->id, 'source' => $offer->source, 'quantity' => $offer->quantity, 'unit' => $offer->unit,
                'price_pkr' => $offer->price_pkr, 'price_basis' => $offer->price_basis, 'gross_pkr' => $this->money($gross),
                'costs' => $costs, 'commission_pct' => $terms['commission_pct'] ?? null, 'known_cost_pkr' => $this->money($known), 'missing' => $missing,
                'net_pkr' => $missing ? null : $this->money($net), 'net_per_maund_pkr' => $missing ? null : (string) $net->dividedBy($maunds, 2, RoundingMode::HalfUp),
                'maximum_pkr' => $missing ? $this->money($net) : null, 'rank' => null, 'tied' => false, 'exact' => $net];
            if ($missing) {
                $incomplete[] = $row;
            } else {
                $complete[] = $row;
            }
        }
        usort($complete, fn ($a, $b) => $b['exact']->compareTo($a['exact']) ?: $a['id'] <=> $b['id']);
        $previous = null;
        $rank = 0;
        $best = $complete[0]['exact'] ?? null;
        foreach ($complete as $i => &$row) {
            $net = $row['exact'];
            if ($previous === null || ! $net->isEqualTo($previous)) {
                $rank = $i + 1;
            } else {
                $complete[$i - 1]['tied'] = true;
                $row['tied'] = true;
            }
            $row['rank'] = $rank;
            $previous = $net;
            unset($row['exact']);
        }
        unset($row);
        foreach ($incomplete as &$row) {
            $row['could_match_or_lead'] = $best === null || $row['exact']->isGreaterThanOrEqualTo($best);
            unset($row['exact']);
        }
        unset($row);

        return ['complete' => $complete, 'incomplete' => $incomplete];
    }

    private function money(BigDecimal $value): string
    {
        return (string) $value->toScale(2, RoundingMode::HalfUp);
    }
}
