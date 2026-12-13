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

        $recipient = $request->user()->id;
        $page = DB::table('market_notifications as n')
            ->leftJoin('portal_events as e',fn ($join)=>$join->on('e.id','=','n.target_id')->where('n.target_type','moderation'))
            ->leftJoin('market_reports as r','r.id','=','e.report_id')
            ->where('n.recipient_id',$recipient)->orderByDesc('n.id')
            ->paginate(25,['n.*','e.action as moderation_action','e.target_type as subject','e.target_id as subject_id',
                'r.reason as report_reason']);
        $listings=$page->getCollection()->where('subject','listing')->pluck('subject_id')->unique();
        $owned=DB::table('listings')->whereIn('id',$listings)->where('user_id',$recipient)->pluck('id')->flip();
        $accepted=DB::table('crop_offers')->whereIn('listing_id',$listings)->where('provider_id',$recipient)
            ->where('status','accepted')->orderBy('id')->get(['id','listing_id'])->keyBy('listing_id');
        return $page->through(function ($notice) use ($owned,$accepted) {
            if ($notice->subject==='listing') {
                if ($owned->has($notice->subject_id)) {
                    $notice->destination_type='listing'; $notice->destination_id=$notice->subject_id;
                } elseif ($offer=$accepted->get($notice->subject_id)) {
                    $notice->destination_type='offer'; $notice->destination_id=$offer->id;
                }
            }
            unset($notice->subject,$notice->subject_id);
            return $notice;
        });
    }

    public function read(Request $request, int $id)
    {
        $query = DB::table('market_notifications')->where('recipient_id', $request->user()->id)->where('id', $id);
        abort_unless($query->exists(), 404);
        (clone $query)->whereNull('read_at')->update(['read_at' => now()]);

        return response()->json(['data' => $query->first()]);
    }
}
