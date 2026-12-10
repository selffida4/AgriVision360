<?php

namespace App\Http\Controllers\Api;

use App\Models\Listing;
use App\Models\User;
use App\Services\OfferComparison;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OfferComparisonController
{
    public function __invoke(Request $request, int $id, OfferComparison $comparison)
    {
        abort_unless($request->user()->role === User::FARMER, 403);
        $selection = $request->validate(['ids' => ['sometimes', 'array'], 'ids.*' => ['integer', 'min:1', 'distinct']]);

        return DB::transaction(function () use ($request, $id, $selection, $comparison) {
            $listing = Listing::where('user_id', $request->user()->id)->where('category', 'crop')->findOrFail($id);
            $time = now();
            $offers = DB::table('crop_offers')->where('listing_id', $id)->where('status', 'proposed')
                ->where('expires_at', '>', $time)->orderBy('id');
            $candidates = in_array($listing->status, ['active', 'partially_available', 'unavailable', 'paused'], true) && $listing->expires_at?->gt($time)
                ? $offers->get(['id', 'quantity', 'unit', 'quantity_kg', 'price_pkr', 'price_basis', 'estimated_costs', 'source']) : collect();
            $selected = $selection['ids'] ?? null;
            $rows = $selected === null ? $candidates : $candidates->whereIn('id', $selected);

            return response()->json(['data' => ['listing_id' => $id, 'title' => $listing->title, 'eligible_ids' => $candidates->pluck('id')->values()]
                + $comparison->calculate($rows)]);
        });
    }
}
