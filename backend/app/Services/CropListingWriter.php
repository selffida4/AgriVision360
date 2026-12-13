<?php

namespace App\Services;

use App\Models\Farm;
use App\Models\Harvest;
use App\Models\Listing;
use App\Models\User;
use Brick\Math\BigDecimal;
use Illuminate\Validation\ValidationException;

class CropListingWriter
{
    public function __construct(private FarmHierarchy $hierarchy, private CropPlanning $planning, private HarvestStock $stock) {}

    public function save(User $owner, array $input, ?int $listingId): Listing
    {
        $path = Harvest::join('crop_cycles', 'crop_cycles.id', '=', 'harvests.crop_cycle_id')
            ->join('fields', 'fields.id', '=', 'crop_cycles.field_id')->join('farms', 'farms.id', '=', 'fields.farm_id')
            ->where('farms.user_id', $owner->id)->where('harvests.id', $input['harvest_id'])
            ->firstOrFail(['farms.id as farm_id', 'fields.id as field_id', 'crop_cycles.id as cycle_id']);

        return $this->hierarchy->write($owner, Farm::findOrFail($path->farm_id), $path->field_id, function ($farm, $field) use ($input, $listingId, $path, $owner) {
            $cycle = $field->cycles()->lockForUpdate()->findOrFail($path->cycle_id);
            abort_unless(HarvestStock::editable($cycle), 409);
            if (blank($cycle->crop)) {
                throw ValidationException::withMessages(['harvest_id' => 'Record the crop name before listing this batch.']);
            }
            $batch = Harvest::where('crop_cycle_id', $cycle->id)->lockForUpdate()->findOrFail($input['harvest_id']);
            $row = $listingId === null ? new Listing : Listing::where('user_id', $owner->id)->where('harvest_id', $batch->id)->lockForUpdate()->findOrFail($listingId);
            abort_if($row->exists && (! in_array($row->status, ['draft', 'active', 'paused'], true) || $row->expires_at?->isPast()), 409);
            $publish = ($input['publish'] ?? false) && (! $row->exists || $row->status === 'draft');
            $row->listing_category_id = ListingCategories::choose($row,'crop',$input['listing_category_id']??null);
            abort_if($publish && $row->moderation_state,409);
            $kg = $this->planning->kilograms($input['advertised_quantity'], $input['quantity_unit'], 'advertised_quantity');
            $quantityChanged = $row->exists && ($row->quantity_unit !== $input['quantity_unit']
                || ! BigDecimal::of($row->advertised_quantity)->isEqualTo($input['advertised_quantity']));
            if (($publish || $quantityChanged) && BigDecimal::of($kg)->isGreaterThan($this->stock->batch($batch)['remaining_kg'])) {
                throw ValidationException::withMessages(['advertised_quantity' => 'Available stock is insufficient.']);
            }
            if ($publish) {
                $other = Listing::where('harvest_id', $batch->id)->whereIn('status', ['active', 'partially_available', 'unavailable'])->where('expires_at', '>', now());
                if ($row->exists) {
                    $other->where('id', '!=', $row->id);
                }
                abort_if($other->lockForUpdate()->first() !== null, 409);
                $row->first_activated_at = now();
                $row->expires_at = $row->first_activated_at->addDays(30);
                $row->status = 'active';
            }
            $row->forceFill(['category' => 'crop', 'user_id' => $owner->id, 'harvest_id' => $batch->id, 'title' => $cycle->crop,
                'location' => $input['location'], 'description' => $input['description'] ?? null,
                'advertised_quantity' => $row->exists && ! $quantityChanged ? $row->advertised_quantity : $input['advertised_quantity'],
                'quantity_unit' => $input['quantity_unit'], 'price_pkr' => $input['price_pkr'] ?? null, 'billing_unit' => isset($input['price_pkr']) ? $input['billing_unit'] : null]);
            if ($row->isDirty(['price_pkr', 'billing_unit'])) {
                $row->price_updated_at = $row->price_pkr === null ? null : now();
            }
            $row->save();

            return $row->fresh();
        });
    }
}
