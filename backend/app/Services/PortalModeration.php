<?php

namespace App\Services;

use App\Models\Harvest;
use App\Models\Listing;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class PortalModeration
{
    public function context(object $report, bool $lock = false): array
    {
        $listing = $offer = $account = null;
        $query = fn ($table) => DB::table($table)->when($lock,fn ($q) => $q->lockForUpdate());
        if ($report->target_type === 'listing') {
            $listing = $query('listings')->find($report->target_id);
        } elseif ($report->target_type === 'offer') {
            $offer = $query('crop_offers')->find($report->target_id);
            $listing = $offer ? $query('listings')->find($offer->listing_id) : null;
        }
        $owner = match ($report->target_type) {
            'listing' => $listing?->user_id,
            'offer' => $offer?->provider_id ?? ($offer?->source === 'manual' ? $listing?->user_id : null),
            'user' => $report->target_id,
            default => null
        };
        if ($owner) {
            $account = $query('users')->whereIn('role',[User::FARMER,User::PROVIDER])->find($owner,
                ['id','name','role','account_status','admin_revision']);
        }
        $actions = $report->resolved_at ? [] : ['dismiss'];
        if ($report->target_type === 'listing' && $listing) {
            if (!$report->resolved_at && $listing->moderation_state !== 'removed') {
                if (!$listing->moderation_state) { $actions[] = 'hide'; }
                $actions[] = 'remove';
            }
            if ($listing->moderation_state) { $actions[] = 'restore_listing'; }
        }
        if ($account) {
            if (!$report->resolved_at && $account->account_status === 'active') { $actions[]='suspend'; }
            if ($account->account_status === 'suspended') { $actions[]='reinstate'; }
        }
        if ($report->resolved_at) {
            $original=DB::table('portal_events')->where('report_id',$report->id)->oldest('id')->first();
            $actions=array_values(array_filter($actions,fn ($a)=>match($a) {
                'restore_listing'=>$original?->target_type==='listing' && in_array($original->action,['hide','remove'],true),
                'reinstate'=>$original?->target_type==='user' && $original->action==='suspend',
                default=>false,
            }));
        }
        $stamp = hash('sha256',json_encode([$report->id,$report->resolved_at,$report->decision,$listing?->id,$listing?->updated_at,
            $listing?->status,$listing?->moderation_revision,$offer?->status,$account?->admin_revision]));
        return compact('listing','offer','account','actions','stamp');
    }

    public function decide(User $admin, int $id, string $action, string $reason, string $stamp): int
    {
        return DB::transaction(function () use ($admin,$id,$action,$reason,$stamp) {
            $report = DB::table('market_reports')->lockForUpdate()->where('id',$id)->firstOrFail();
            $context = $this->context($report,true);
            abort_unless(hash_equals($context['stamp'],$stamp) && in_array($action,$context['actions'],true),409);
            $account = $context['account'];
            if (in_array($action,['suspend','reinstate'],true)) {
                [$event] = app(AdminAccounts::class)->change($admin,$account->id,$action,$reason,$account->admin_revision,$id);
            } elseif ($action==='dismiss') {
                $event = PortalAudit::record($admin,$action,'report',$id,$reason,'pending','resolved',$id);
            } else {
                $event = $this->listingChange($admin,$context['listing'],$action,$reason,$id);
            }
            if (!$report->resolved_at) {
                DB::table('market_reports')->where('id',$id)->update(['decision'=>$action,'resolved_at'=>now()]);
            }
            foreach (array_unique(array_filter([$report->reporter_id,$account?->id])) as $recipient) {
                if (!DB::table('market_notifications')->where(['recipient_id'=>$recipient,'target_type'=>'moderation','target_id'=>$event])->exists()) {
                    $this->notify($recipient,'report_decision',$event);
                }
            }
            return $event;
        },3);
    }

    public function restore(User $admin,int $id,int $revision,string $reason): int
    {
        return DB::transaction(function () use ($admin,$id,$revision,$reason) {
            $listing = DB::table('listings')->whereNotNull('moderation_state')->lockForUpdate()->where('id',$id)->firstOrFail();
            abort_unless($listing->moderation_revision == $revision,409);
            return $this->listingChange($admin,$listing,'restore_listing',$reason,null);
        },3);
    }

    private function listingChange(User $admin,object $listing,string $action,string $reason,?int $report): int
    {
        $state = match ($action) {'hide'=>'hidden','remove'=>'removed','restore_listing'=>null};
        if ($action==='restore_listing' && in_array($listing->status,['active','partially_available','unavailable'],true)
            && $listing->expires_at > now()->toDateTimeString()) {
            abort_unless(User::whereKey($listing->user_id)->where('account_status','active')->lockForUpdate()->first(),409);
            if ($listing->listing_category_id) {
                abort_unless(DB::table('listing_categories')->where('id',$listing->listing_category_id)->where('active',true)->lockForUpdate()->first(),409);
            }
            if ($listing->harvest_id) {
                $batch = Harvest::lockForUpdate()->findOrFail($listing->harvest_id);
                $cycle = DB::table('crop_cycles as c')->join('fields as f','c.field_id','=','f.id')->join('farms as a','a.id','=','f.farm_id')
                    ->where('c.id',$batch->crop_cycle_id)->whereNull('f.archived_at')->whereNull('a.archived_at')->whereNotIn('c.status',['completed','archived'])->lockForUpdate()->first(['c.id']);
                abort_unless($cycle,409);
                abort_if(Listing::where('harvest_id',$batch->id)->whereKeyNot($listing->id)->whereIn('status',['active','partially_available','unavailable'])->where('expires_at','>',now())->lockForUpdate()->first(),409);
            }
        }
        DB::table('listings')->where('id',$listing->id)->update(['moderation_state'=>$state,'moderation_revision'=>$listing->moderation_revision+1,'updated_at'=>now()]);
        $event = PortalAudit::record($admin,$action,'listing',$listing->id,$reason,$listing->moderation_state,$state??'cleared',$report);
        $recipients = [$listing->user_id];
        if ($action==='remove') {
            foreach (DB::table('crop_offers')->where('listing_id',$listing->id)->whereIn('status',['proposed','accepted'])->orderBy('id')->lockForUpdate()->get() as $offer) {
                if ($offer->status==='accepted') { $recipients[]=$offer->provider_id; continue; }
                DB::table('crop_offers')->where('id',$offer->id)->update(['status'=>'ended','ended_reason'=>'listing_removed','updated_at'=>now()]);
                DB::table('crop_offer_history')->insert(['offer_id'=>$offer->id,'actor_id'=>$admin->id,'status'=>'ended','reason'=>'listing_removed','created_at'=>now()]);
            }
        }
        foreach (array_unique(array_filter($recipients)) as $recipient) { $this->notify($recipient,'listing_moderated',$event); }
        return $event;
    }

    private function notify(int $recipient,string $event,int $eventId): void
    {
        DB::table('market_notifications')->insert(['recipient_id'=>$recipient,'event'=>$event,'target_type'=>'moderation','target_id'=>$eventId,'created_at'=>now()]);
    }
}
