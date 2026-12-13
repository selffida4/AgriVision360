<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\ProviderListingRequest;
use App\Models\Listing;
use App\Models\User;
use App\Services\HarvestStock;
use App\Services\ListingLifecycle;
use App\Services\MarketOffers;
use App\Services\MarketReportIntake;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

class MarketplaceListingController
{
    public function transition(Request $request, int $id, string $action, ListingLifecycle $lifecycle)
    {
        app(MarketOffers::class)->expire();

        return response()->json(['data' => $lifecycle->change($request->user(), $id, $action)]);
    }

    public function options()
    {
        $categories = DB::table('listing_categories')->where('active',true)->orderBy('id')->get(['id','family','legacy_key','name_en','name_ur']);
        return response()->json(['data' => ['billing_units' => Listing::BILLING, 'report_reasons' => MarketReportIntake::REASONS,'categories'=>$categories]]);
    }

    public function index(Request $request)
    {
        $query = $request->boolean('mine') ? Listing::where('user_id', $request->user()->id) : Listing::discoverable($request->user());
        $filters = $request->validate([
            'q' => ['nullable', 'string', 'max:255'], 'category' => ['nullable', 'string', 'max:32'],
            'listing_category_id' => ['nullable','integer','min:1'],
            'crop' => ['nullable', 'string', 'max:255'], 'location' => ['nullable', 'string', 'max:255'],
            'availability' => ['nullable', 'string', 'max:255'],
        ]);
        foreach (['q' => 'title', 'crop' => 'title', 'location' => 'location', 'availability' => 'availability'] as $key => $column) {
            if (isset($filters[$key])) {
                $query->where($column, 'like', '%'.$filters[$key].'%');
            }
        }
        if (isset($filters['crop'])) {
            $query->where('category', 'crop');
        }
        if (isset($filters['listing_category_id'])) { $query->where('listing_category_id',$filters['listing_category_id']); }
        if (isset($filters['category'])) {
            $query->where('category', $filters['category']);
        }
        $favourites = DB::table('listing_favourites')->where('user_id', $request->user()->id);
        if ($request->boolean('available_only')) {
            $query->whereIn('status', ['active', 'partially_available'])->where('expires_at', '>', now())
                ->where(fn ($q) => $q->where('category', '!=', 'crop')->orWhereIn('harvest_id', app(HarvestStock::class)->availableIds()));
        }
        if ($request->boolean('saved')) {
            $query->whereIn('id', (clone $favourites)->select('listing_id'));
        }
        $page = $query->orderByDesc('id')->paginate(20);
        $page->setCollection($this->projectRows($page->getCollection(), $request));

        return $page;
    }

    public function show(Request $request, int $id)
    {
        $rows = Listing::whereKey($id)->where(fn ($q) => $q->where('user_id', $request->user()->id)
            ->orWhereIn('id', Listing::discoverable($request->user())->select('id')))->get();
        abort_if($rows->isEmpty(), 404);

        $row = $rows->first();
        $owner = User::findOrFail($row->user_id);
        $viewer = $request->user();
        $maySeeContact = $owner->contact_visibility === 'all_signed_in' || ($owner->contact_visibility === 'deal_contacts' && (
            DB::table('market_enquiries')->where('listing_id', $id)->where('sender_id', $viewer->id)->exists()
            || DB::table('crop_offers')->where('listing_id', $id)->where('provider_id', $viewer->id)->where('source', 'in_app')->exists()
        ));
        $data = $this->projectRows($rows, $request)->first();
        $data['can_enquire'] = $row->user_id !== $viewer->id && in_array($data['status'], ['active', 'partially_available'], true);
        $data['can_propose'] = $data['can_enquire'] && $row->category === 'crop' && $viewer->role === User::PROVIDER;
        if ($maySeeContact) {
            $data['contact_phone'] = $owner->phone;
        }

        return response()->json(['data' => $data]);
    }

    private function projectRows(Collection $page, Request $request): Collection
    {
        $saved = DB::table('listing_favourites')->where('user_id', $request->user()->id)->whereIn('listing_id', $page->pluck('id'))->pluck('listing_id')->flip();

        $images = DB::table('listing_images')->whereIn('listing_id', $page->pluck('id'))->orderBy('id')->get(['id', 'listing_id'])->groupBy('listing_id');

        $batches = app(HarvestStock::class)->quantities()->whereIn('h.id', $page->pluck('harvest_id')->filter())->get()->keyBy('id');

        return $page->map(function (Listing $row) use ($saved, $images, $batches, $request) {
            $batch = $batches->get($row->harvest_id);
            $balance = $batch ? app(HarvestStock::class)->balance($batch->quantity_kg, $batch->lost, $batch->reserved,$batch->sold) : null;
            $status = $row->status;
            if ($row->expires_at?->isPast() && ! in_array($status, ['closed', 'removed'], true)) {
                $status = 'expired';
            } elseif (in_array($status, ['active', 'partially_available'], true) && ($balance['remaining_kg'] ?? null) === '0.000') {
                $status = 'unavailable';
            } elseif ($status === 'active' && $balance && ($balance['reserved_kg'] !== '0.000'||$balance['sold_kg']!=='0.000')) {
                $status = 'partially_available';
            }

            return array_merge($this->projection($row, $saved->has($row->id)), [
                'status' => $row->moderation_state ?? $status, 'remaining_kg' => $balance['remaining_kg'] ?? null,
                'harvest_id' => $row->user_id === $request->user()->id ? $row->harvest_id : null,
                'stale_price' => $row->category === 'crop' && $row->price_pkr !== null && $row->price_updated_at?->addDays(14)->lte(now()),
                'image_ids' => $images->get($row->id, collect())->pluck('id'),
            ]);
        });
    }

    private function projection(Listing $row, bool $saved): array
    {
        return $row->only(['id', 'user_id', 'category', 'listing_category_id', 'title', 'location', 'description', 'availability', 'status',
            'advertised_quantity', 'quantity_unit', 'price_pkr', 'billing_unit', 'price_updated_at', 'expires_at'])
            + ['favourite' => $saved];
    }

    public function favourite(Request $request, int $id)
    {
        $values = $request->validate(['saved' => ['required', 'boolean']]);
        $actor = $request->user();

        return DB::transaction(function () use ($values, $actor, $id) {
            $key = ['user_id' => $actor->id, 'listing_id' => $id];
            if ($values['saved']) {
                Listing::discoverable($actor)->where('user_id', '!=', $actor->id)->lockForUpdate()->findOrFail($id);
                DB::table('listing_favourites')->insertOrIgnore($key);
            } else {
                DB::table('listing_favourites')->where($key)->delete();
            }

            return response()->json(['data' => ['saved' => (bool) $values['saved']]]);
        });
    }

    public function save(ProviderListingRequest $request, ?int $id = null)
    {
        return DB::transaction(function () use ($request, $id) {
            $row = $id === null ? new Listing : Listing::where('user_id', $request->user()->id)->lockForUpdate()->findOrFail($id);
            abort_if($row->exists && (! in_array($row->status, ['draft', 'active', 'paused'], true) || $row->expires_at?->isPast()), 409);
            $row->user_id = $request->user()->id;
            $row->listing_category_id = \App\Services\ListingCategories::choose($row,$request->validated('category'),$request->validated('listing_category_id'));
            abort_if($request->boolean('publish') && $row->moderation_state,409);
            $row->fill($request->safe()->except(['publish','listing_category_id']));
            if ($row->isDirty(['price_pkr', 'billing_unit'])) {
                $row->price_updated_at = now();
            }
            if ($request->boolean('publish') && $row->first_activated_at === null) {
                $row->status = 'active';
                $row->first_activated_at = now();
                $row->expires_at = $row->first_activated_at->addDays(30);
            }
            $row->save();

            return response()->json(['data' => $row->fresh()], $id === null ? 201 : 200);
        });
    }
}
