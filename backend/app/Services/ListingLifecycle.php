<?php

namespace App\Services;

use App\Models\Farm;
use App\Models\Harvest;
use App\Models\Listing;
use App\Models\User;
use Brick\Math\BigDecimal;
use Illuminate\Support\Facades\DB;

class ListingLifecycle
{
    public function change(User $owner, int $id, string $action): Listing
    {
        $listing = Listing::where('user_id', $owner->id)->findOrFail($id);
        $transition = function (?Harvest $batch = null) use ($owner, $id, $action) {
            $row = Listing::where('user_id', $owner->id)->lockForUpdate()->findOrFail($id);
            abort_if($row->expires_at?->lte(now()) || ($action === 'resume' && $row->moderation_state !== null), 409);
            $newStatus = match ($action) {
                'pause' => in_array($row->status, ['active', 'partially_available', 'unavailable'], true) ? 'paused' : null,
                'resume' => $row->status === 'paused' ? 'active' : null,
                'close' => in_array($row->status, ['draft', 'active', 'partially_available', 'unavailable', 'paused'], true) ? 'closed' : null,
                default => null,
            };
            abort_unless($newStatus !== null, 409);
            if ($action === 'resume') { ListingCategories::choose($row,$row->category,$row->listing_category_id); }
            if ($batch && $action === 'resume') {
                abort_if(BigDecimal::of(app(HarvestStock::class)->batch($batch)['remaining_kg'])->isZero(), 409);
                abort_if(Listing::where('harvest_id', $batch->id)->where('id', '!=', $row->id)->whereIn('status', ['active', 'partially_available', 'unavailable'])
                    ->where('expires_at', '>', now())->lockForUpdate()->first() !== null, 409);
            }
            if ($action === 'close') {
                foreach (DB::table('crop_offers')->where('listing_id', $id)->where('status', 'proposed')->lockForUpdate()->pluck('id') as $offer) {
                    DB::table('crop_offer_history')->insert(['offer_id' => $offer, 'actor_id' => $owner->id, 'status' => 'ended', 'reason' => 'listing_closed', 'created_at' => now()]);
                }
                DB::table('crop_offers')->where('listing_id', $id)->where('status', 'proposed')->update(['status' => 'ended', 'ended_reason' => 'listing_closed', 'updated_at' => now()]);
            }
            $row->status = $newStatus;
            $row->save();

            return $row;
        };
        if ($listing->harvest_id === null) {
            return DB::transaction(fn () => $transition(), 3);
        }
        $path = Harvest::join('crop_cycles', 'crop_cycles.id', '=', 'harvests.crop_cycle_id')->join('fields', 'fields.id', '=', 'crop_cycles.field_id')
            ->where('harvests.id', $listing->harvest_id)->firstOrFail(['crop_cycles.id as cycle_id', 'fields.id as field_id', 'fields.farm_id']);

        return app(FarmHierarchy::class)->write($owner, Farm::findOrFail($path->farm_id), $path->field_id, function ($farm, $field) use ($path, $listing, $transition, $action) {
            $cycle = $field->cycles()->lockForUpdate()->findOrFail($path->cycle_id);
            abort_if($action === 'resume' && ! HarvestStock::editable($cycle), 409);

            return $transition(Harvest::where('crop_cycle_id', $cycle->id)->lockForUpdate()->findOrFail($listing->harvest_id));
        });
    }
}
