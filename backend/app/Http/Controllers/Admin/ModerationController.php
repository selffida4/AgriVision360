<?php

namespace App\Http\Controllers\Admin;

use App\Services\PortalModeration;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

class ModerationController
{
    public function index(Request $request)
    {
        $v=$request->validate(['state'=>'nullable|in:pending,resolved,all,moderated','target_type'=>'nullable|in:listing,offer,user','q'=>'nullable|integer|min:1','target_id'=>'nullable|integer|min:1']);
        $state=$v['state']??'pending';
        $rows=$state==='moderated' ? DB::table('listings')->whereNotNull('moderation_state') : DB::table('market_reports')
            ->when($state==='pending',fn ($q)=>$q->whereNull('resolved_at'))->when($state==='resolved',fn ($q)=>$q->whereNotNull('resolved_at'))
            ->when($v['target_type']??null,fn ($q,$t)=>$q->where('target_type',$t))->when($v['target_id']??null,fn ($q,$id)=>$q->where('target_id',$id));
        $rows=$rows->when($v['q']??null,fn ($q,$id)=>$q->where('id',$id))->orderByDesc('id')->paginate(20)->withQueryString();
        return view('admin.reports',compact('rows','state'));
    }

    public function show(int $id,PortalModeration $service)
    {
        app(\App\Services\MarketOffers::class)->expire();
        $report=DB::table('market_reports')->where('id',$id)->firstOrFail();
        $context=$service->context($report);
        $images=$report->target_type==='listing' ? DB::table('listing_images')->where('listing_id',$report->target_id)->pluck('id') : collect();
        $history=DB::table('portal_events')->where('report_id',$id)->orderBy('id')->get();
        $intake=DB::table('market_report_intakes')->where('report_id',$id)->first();
        $batch = $context['listing']?->harvest_id ? \App\Models\Harvest::find($context['listing']->harvest_id) : null;
        $remaining = $batch ? app(\App\Services\HarvestStock::class)->batch($batch)['remaining_kg'] : null;
        $relatedListingReports=$report->target_type==='offer' && $context['listing']
            ? DB::table('market_reports')->where(['target_type'=>'listing','target_id'=>$context['listing']->id])->whereNull('resolved_at')->orderByDesc('id')->pluck('id') : collect();
        return view('admin.report',$context+compact('report','images','history','intake','remaining','relatedListingReports'));
    }

    public function evidence(int $id,int $image)
    {
        $report=DB::table('market_reports')->where('target_type','listing')->where('id',$id)->firstOrFail();
        $photo=DB::table('listing_images')->where('listing_id',$report->target_id)->whereIn('mime',['image/jpeg','image/png','image/webp'])->where('id',$image)->firstOrFail();
        return Storage::disk('local')->response($photo->path,null,['Content-Type'=>$photo->mime],'inline');
    }

    public function decide(Request $request,int $id,PortalModeration $service)
    {
        $v=$request->validate(['action'=>'required|in:dismiss,hide,remove,restore_listing,suspend,reinstate','reason'=>'required|string|max:255','confirm'=>'accepted','stamp'=>'required|string|size:64']);
        app(\App\Services\MarketOffers::class)->expire();
        $event=$service->decide($request->user(),$id,$v['action'],$v['reason'],$v['stamp']);
        return redirect()->route('admin.reports.show',$id)->with('success','Action recorded')->with('event',$event);
    }

    public function listing(int $id)
    {
        $listing=DB::table('listings')->whereNotNull('moderation_state')->where('id',$id)->firstOrFail();
        $history=DB::table('portal_events')->where(['target_type'=>'listing','target_id'=>$id])->orderByDesc('id')->get();
        return view('admin.moderated',compact('listing','history'));
    }

    public function restore(Request $request,int $id,PortalModeration $service)
    {
        $v=$request->validate(['confirm'=>'accepted','revision'=>'required|integer|min:0','reason'=>'required|string|max:255']);
        $event=$service->restore($request->user(),$id,$v['revision'],$v['reason']);
        return redirect()->route('admin.reports',['state'=>'moderated'])->with('success','Action recorded')->with('event',$event);
    }
}
