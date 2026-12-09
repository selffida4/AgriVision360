<?php

namespace App\Services;

use App\Models\Listing;
use App\Models\User;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Facades\DB;

class MarketReportIntake
{
    public const REASONS = ['suspected_fraud', 'misleading_information', 'abusive_or_inappropriate_content', 'spam', 'other'];

    public function submit(User $actor, array $input): array
    {
        return DB::transaction(function () use ($actor, $input) {
            User::whereKey($actor->id)->lockForUpdate()->firstOrFail();
            $target = (int) $input['target_id'];
            $reason = $input['reason'];
            $explanation = $input['explanation'] ?? null;
            $type = $input['target_type'];
            $existing = DB::table('market_reports')->where('reporter_id', $actor->id)->where('submission_key', $input['submission_key'])->first();
            if ($existing) {
                abort_unless($existing->target_type === $type && (int) $existing->target_id === $target && $existing->reason === $reason && $existing->explanation === $explanation, 409);

                return [(int) $existing->id, false];
            }
            $this->targetLabel($actor, $type, $target);
            $time = now();
            $id = DB::table('market_reports')->insertGetId([
                'reporter_id' => $actor->id, 'target_type' => $type, 'target_id' => $target,
                'reason' => $reason, 'explanation' => $explanation, 'submission_key' => $input['submission_key'], 'created_at' => $time,
            ]);
            DB::table('market_report_intakes')->insert(['report_id' => $id, 'actor_id' => $actor->id, 'received_at' => $time]);

            return [$id, true];
        }, 3);
    }

    public function targetLabel(User $actor, string $type, int $target): string
    {
        $label = match ($type) {
            'listing' => Listing::discoverable($actor)->where('user_id', '!=', $actor->id)->whereKey($target)->value('title'),
            'offer' => $this->participantOffers($actor)->where('crop_offers.id', $target)->value('listings.title'),
            'user' => $target !== $actor->id && (
                Listing::discoverable($actor)->where('user_id', $target)->exists() ||
                $this->participantOffers($actor)->where(fn ($q) => $q->where('provider_id', $target)->orWhere('listings.user_id', $target))->exists()
            ) ? User::whereKey($target)->value('name') : null,
            default => null,
        };
        abort_if($label === null, 404);

        return $label;
    }

    private function participantOffers(User $actor): Builder
    {
        return DB::table('crop_offers')->join('listings', 'listings.id', '=', 'crop_offers.listing_id')
            ->where('crop_offers.source', 'in_app')
            ->where(fn ($q) => $q->where('provider_id', $actor->id)->orWhere('listings.user_id', $actor->id));
    }
}
