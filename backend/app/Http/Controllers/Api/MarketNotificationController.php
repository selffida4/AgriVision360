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

        return DB::table('market_notifications as n')
            ->leftJoin('portal_events as e',fn ($join)=>$join->on('e.id','=','n.target_id')->where('n.target_type','moderation'))
            ->where('n.recipient_id',$request->user()->id)->orderByDesc('n.id')
            ->paginate(25,['n.*','e.action as moderation_action']);
    }

    public function read(Request $request, int $id)
    {
        $query = DB::table('market_notifications')->where('recipient_id', $request->user()->id)->where('id', $id);
        abort_unless($query->exists(), 404);
        (clone $query)->whereNull('read_at')->update(['read_at' => now()]);

        return response()->json(['data' => $query->first()]);
    }
}
