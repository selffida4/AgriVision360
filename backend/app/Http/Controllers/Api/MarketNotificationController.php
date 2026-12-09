<?php

namespace App\Http\Controllers\Api;

use App\Services\MarketOffers;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class MarketNotificationController
{
    public function index(Request $request, MarketOffers $offers)
    {
        $offers->expire();

        return DB::table('market_notifications')->where('recipient_id', $request->user()->id)->orderByDesc('id')->paginate(25);
    }

    public function read(Request $request, int $id)
    {
        $query = DB::table('market_notifications')->where('recipient_id', $request->user()->id)->where('id', $id);
        abort_unless($query->exists(), 404);
        (clone $query)->whereNull('read_at')->update(['read_at' => now()]);

        return response()->json(['data' => $query->first()]);
    }
}
