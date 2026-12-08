<?php

namespace App\Http\Controllers\Api;

use App\Models\Harvest;
use App\Services\HarvestStock;
use Illuminate\Http\Request;

class MarketplaceHarvestController
{
    public function __invoke(Request $request, HarvestStock $stock)
    {
        $batches = Harvest::query()
            ->join('crop_cycles', 'crop_cycles.id', '=', 'harvests.crop_cycle_id')
            ->join('fields', 'fields.id', '=', 'crop_cycles.field_id')
            ->join('farms', 'farms.id', '=', 'fields.farm_id')
            ->where('farms.user_id', $request->user()->id)
            ->whereNull('farms.archived_at')
            ->whereNull('fields.archived_at')
            ->whereNotIn('crop_cycles.status', ['completed', 'archived'])
            ->select(['harvests.*', 'crop_cycles.crop', 'fields.name as field_name', 'farms.name as farm_name'])
            ->withSum(['losses as lost_kg' => fn ($query) => $query->whereNull('reversed_at')], 'quantity_kg')
            ->orderByDesc('harvests.harvest_date')->orderByDesc('harvests.id')
            ->paginate(20);

        return $batches->through(fn (Harvest $batch) => [
            'id' => $batch->id,
            'crop' => $batch->crop,
            'field' => $batch->field_name,
            'farm' => $batch->farm_name,
            'harvest_date' => $batch->harvest_date,
            'quantity' => $batch->quantity,
            'unit' => $batch->unit,
            'balance' => $stock->batch($batch),
        ]);
    }
}
