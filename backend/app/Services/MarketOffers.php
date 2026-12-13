<?php

namespace App\Services;

use App\Models\Harvest;
use App\Models\Listing;
use App\Models\User;
use Brick\Math\BigDecimal;
use Illuminate\Support\Facades\DB;

class MarketOffers
{
    public function __construct(private HarvestStock $stock, private CropPlanning $planning) {}

    private function write(int $id, callable $action)
    {
        $batchId = Listing::whereKey($id)->where('category', 'crop')->value('harvest_id');
        abort_unless($batchId, 404);

        return DB::transaction(function () use ($id, $batchId, $action) {
            $batch = Harvest::lockForUpdate()->findOrFail($batchId);
            $listing = Listing::where('harvest_id', $batchId)->lockForUpdate()->findOrFail($id);

            return $action($batch, $listing);
        }, 3);
    }

    private function record(int $offer, ?int $actor, string $status, ?string $reason = null): void
    {
        DB::table('crop_offer_history')->insert(['offer_id' => $offer, 'actor_id' => $actor, 'status' => $status, 'reason' => $reason, 'created_at' => now()]);
    }

    private function notify(int $recipient, string $event, string $type, int $id): void
    {
        DB::table('market_notifications')->insertOrIgnore(['recipient_id' => $recipient, 'event' => $event, 'target_type' => $type, 'target_id' => $id, 'created_at' => now()]);
    }

    public function expire(): void
    {
        $time = now();
        Listing::whereIn('status', ['active', 'partially_available', 'paused', 'unavailable'])->where('expires_at', '<=', $time)->chunkById(100, function ($rows) use ($time) {
            foreach ($rows as $candidate) {
                DB::transaction(function () use ($candidate, $time) {
                    $l = Listing::lockForUpdate()->find($candidate->id);
                    if (! $l || ! in_array($l->status, ['active', 'partially_available', 'paused', 'unavailable'], true) || $l->expires_at->gt($time)) {
                        return;
                    }
                    $l->status = 'expired';
                    $l->save();
                    $this->notify($l->user_id, 'listing_expired', 'listing', $l->id);
                    foreach (DB::table('crop_offers')->where('listing_id', $l->id)->where('status', 'proposed')->lockForUpdate()->get() as $offer) {
                        if ($offer->expires_at < $l->expires_at->format('Y-m-d H:i:s')) {
                            $this->expireOffer($offer, $l->user_id);
                        } else {
                            DB::table('crop_offers')->where('id', $offer->id)->update(['status' => 'ended', 'ended_reason' => 'listing_expired', 'updated_at' => now()]);
                            $this->record($offer->id, null, 'ended', 'listing_expired');
                        }
                    }
                }, 3);
            }
        });
        DB::table('crop_offers')->where('status', 'proposed')->where('expires_at', '<=', $time)->chunkById(100, function ($rows) {
            foreach ($rows as $candidate) {
                DB::transaction(function () use ($candidate) {
                    $l = Listing::lockForUpdate()->findOrFail($candidate->listing_id);
                    $offer = DB::table('crop_offers')->where('id', $candidate->id)->lockForUpdate()->first();
                    if ($offer && $offer->status === 'proposed') {
                        $this->expireOffer($offer, $l->user_id);
                    }
                }, 3);
            }
        });
    }

    private function expireOffer(object $offer, int $owner): void
    {
        DB::table('crop_offers')->where('id', $offer->id)->update(['status' => 'expired', 'ended_reason' => 'validity_expired', 'updated_at' => now()]);
        $this->record($offer->id, null, 'expired', 'validity_expired');
        $this->notify($owner, 'offer_expired', 'offer', $offer->id);
        if ($offer->provider_id) {
            $this->notify($offer->provider_id, 'offer_expired', 'offer', $offer->id);
        }
    }

    public function submit(User $actor, int $id, array $v): array
    {
        $manual = $actor->role === User::FARMER;
        $kg = $this->planning->kilograms($v['quantity'], $v['unit'], 'quantity');

        return $this->write($id, function ($batch, $l) use ($actor, $manual, $kg, $v) {
            if ($manual) {
                abort_unless($l->user_id === $actor->id, 403);
            } else {
                abort_unless($actor->role === User::PROVIDER && $l->user_id !== $actor->id, 403);
            }
            abort_unless(User::whereKey($actor->id)->where('account_status','active')->lockForUpdate()->first(),403);
            ksort($v);
            $hash = hash('sha256', json_encode([$actor->id, $v], JSON_THROW_ON_ERROR));
            $existing = DB::table('crop_offers')->where('listing_id', $l->id)->where('submission_key', $v['submission_key'])->lockForUpdate()->first();
            if ($existing) {
                abort_unless($existing->submission_hash === $hash, 409);

                return [$existing->id, false];
            }
            abort_unless(in_array($l->status, ['active', 'partially_available'], true) && $l->expires_at?->isFuture() && ($manual || Listing::discoverable($actor)->whereKey($l->id)->exists()), 409);
            abort_if($l->moderation_state !== null, 409);
            abort_unless($this->editableBatch($batch), 409);
            abort_if($this->stock->batch($batch)['remaining_kg'] === '0.000', 409);
            $at = now();
            $offer = DB::table('crop_offers')->insertGetId(['listing_id' => $l->id, 'provider_id' => $manual ? null : $actor->id, 'source' => $manual ? 'manual' : 'in_app', 'status' => 'proposed',
                'quantity' => $v['quantity'], 'unit' => $v['unit'], 'quantity_kg' => $kg, 'price_pkr' => $v['price_pkr'], 'price_basis' => $v['price_basis'],
                'estimated_costs' => json_encode($v['estimated_costs'] ?? (object) [], JSON_THROW_ON_ERROR), 'buyer_name' => $manual ? ($v['buyer_name'] ?? null) : null, 'buyer_contact' => $manual ? ($v['buyer_contact'] ?? null) : null,
                'expires_at' => $at->copy()->addMinutes($manual ? 1440 : $v['valid_minutes']), 'created_at' => $at, 'updated_at' => $at, 'submission_hash' => $hash, 'submission_key' => $v['submission_key']]);
            $this->record($offer, $actor->id, 'proposed');
            if (! $manual) {
                $this->notify($l->user_id, 'offer_received', 'offer', $offer);
            }

            return [$offer, true];
        });
    }

    public function change(User $actor, int $id, string $action): void
    {
        $listing = DB::table('crop_offers')->where('id', $id)->value('listing_id');
        abort_unless($listing, 404);
        $this->write($listing, function ($batch, $l) use ($actor, $id, $action) {
            $offer = DB::table('crop_offers')->where('id', $id)->lockForUpdate()->firstOrFail();
            abort_unless(User::whereKey($actor->id)->where('account_status','active')->lockForUpdate()->first(),403);
            $owner = $l->user_id === $actor->id;
            $provider = $offer->provider_id === $actor->id;
            abort_unless($owner || $provider, 404);
            abort_unless($offer->source === 'in_app', 409);
            abort_unless(match ($action) {
                'accept','decline' => $owner,'withdraw' => $provider,'cancel' => $provider || $owner,default => false
            }, 403);
            $status = ['accept' => 'accepted', 'decline' => 'declined', 'withdraw' => 'withdrawn', 'cancel' => 'cancelled'][$action];
            if ($offer->status === $status) {
                return;
            }
            if ($action === 'cancel') {
                abort_unless($offer->status === 'accepted', 409);
            } else {
                abort_unless($offer->status === 'proposed' && $offer->expires_at > now()->format('Y-m-d H:i:s'), 409);
                if ($action === 'accept') {
                    abort_if($l->moderation_state !== null, 409);
                    abort_unless(User::whereIntegerInRaw('id',[$l->user_id,$offer->provider_id])->where('account_status','active')->orderBy('id')->lockForUpdate()->get(['id'])->count()===2,409);
                    abort_unless(in_array($l->status, ['active', 'partially_available'], true) && $l->expires_at?->isFuture() && $this->editableBatch($batch) && User::whereKey($offer->provider_id)->where('account_status', 'active')->exists(), 409);
                    abort_if(BigDecimal::of($this->stock->batch($batch)['remaining_kg'])->isLessThan($offer->quantity_kg), 409);
                }
            }
            DB::table('crop_offers')->where('id', $id)->update(['status' => $status, 'updated_at' => now()]);
            $this->record($id, $actor->id, $status);
            $this->notify($owner ? $offer->provider_id : $l->user_id, 'offer_'.$status, 'offer', $id);
        });
    }

    private function editableBatch(Harvest $batch): bool
    {
        return DB::table('crop_cycles as c')->join('fields as f', 'f.id', '=', 'c.field_id')->join('farms as farm', 'farm.id', '=', 'f.farm_id')
            ->where('c.id', $batch->crop_cycle_id)->whereNotIn('c.status', ['archived', 'completed'])->whereNull('farm.archived_at')->whereNull('f.archived_at')->exists();
    }

    public function visible(User $actor)
    {
        return DB::table('crop_offers as o')->join('listings as l', 'l.id', '=', 'o.listing_id')
            ->where(fn ($q) => $q->where('l.user_id', $actor->id)->orWhere('o.provider_id', $actor->id))
            ->select(['o.id', 'o.listing_id', 'o.provider_id', 'o.source', 'o.status', 'o.quantity', 'o.unit', 'o.quantity_kg', 'o.price_pkr', 'o.price_basis', 'o.estimated_costs',
                'o.buyer_name', 'o.buyer_contact', 'o.expires_at', 'o.ended_reason', 'o.created_at', 'l.user_id as owner_id', 'l.title', 'l.status as listing_status', 'l.moderation_state', 'l.harvest_id', 'l.expires_at as listing_expires']);
    }

    public function project(object $row, User $actor): array
    {
        $batch = $row->harvest_id ? Harvest::findOrFail($row->harvest_id) : null;
        $stock = $batch ? $this->stock->batch($batch) : null;
        $eligible = $row->source === 'in_app' && $row->status === 'proposed' && $row->expires_at > now()->format('Y-m-d H:i:s');
        $data = (array) $row;
        unset($data['harvest_id']);
        $data['estimated_costs'] = (object) json_decode($row->estimated_costs ?? '{}', true);
        $data['remaining_kg'] = $stock['remaining_kg'] ?? null;
        $owner = $row->owner_id === $actor->id;
        if ($owner && $batch && $row->status === 'accepted' && $row->source === 'in_app') {
            $data['sale_cycle_id'] = $batch->crop_cycle_id;
        }
        $data['can_accept'] = $owner && $eligible && in_array($row->listing_status, ['active', 'partially_available'], true)
            && $row->moderation_state === null
            && $row->listing_expires > now()->format('Y-m-d H:i:s') && $stock && $this->editableBatch($batch)
            && User::whereKey($row->provider_id)->where('account_status', 'active')->exists()
            && BigDecimal::of($stock['remaining_kg'])->isGreaterThanOrEqualTo($row->quantity_kg);
        $data['can_cancel'] = $row->status === 'accepted' && $row->source === 'in_app';
        $data['can_decline'] = $owner && $eligible;
        $data['can_withdraw'] = ! $owner && $eligible;

        return $data;
    }
}
