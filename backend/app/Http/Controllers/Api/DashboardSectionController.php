<?php

namespace App\Http\Controllers\Api;

use App\Models\Listing;
use App\Models\User;
use App\Services\CropAdvice;
use App\Services\HarvestStock;
use App\Services\SaleLedger;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class DashboardSectionController
{
    public function __invoke(Request $request, string $section, HarvestStock $stock)
    {
        $actor = $request->user();
        $id = $actor->id;
        $farmer = $actor->role === User::FARMER;
        if ($section === 'recommendations') {
            abort_unless($farmer, 403);
            $v = $request->validate(['offset_minutes' => ['required', 'integer', 'between:-840,840']]);

            return response()->json(['data' => ['current' => count(app(CropAdvice::class)->current($actor, now('UTC')->addMinutes((int) $v['offset_minutes'])->toDateString()))]]);
        }
        $cycles = DB::table('crop_cycles as c')->join('fields as f', 'f.id', '=', 'c.field_id')->join('farms as a', 'a.id', '=', 'f.farm_id')->where('a.user_id', $id)->select('c.id');
        $listings = DB::table('listings')->where('user_id', $id);
        if ($farmer && in_array($section, ['fields', 'cycles'], true)) {
            $fields = DB::table('fields as f')->join('farms as a', 'a.id', '=', 'f.farm_id')->where('a.user_id', $id)->whereNull('a.archived_at')->whereNull('f.archived_at');
            $targets = $section === 'fields' ? $fields->orderBy('f.name')->get(['a.id as farm_id', 'a.name as farm', 'f.id as field_id', 'f.name as field']) :
                $fields->join('crop_cycles as c', 'c.field_id', '=', 'f.id')->whereNotIn('c.status', ['completed', 'archived'])->orderByDesc('c.id')->get(['a.id as farm_id', 'a.name as farm', 'f.id as field_id', 'f.name as field', 'c.id as cycle_id', 'c.crop']);

            return response()->json(['data' => $targets]);
        }
        if ($section === 'notifications') {
            $data = ['unread' => DB::table('market_notifications')->where('recipient_id', $id)->whereNull('read_at')->count()];
        } elseif ($section === 'offers') {
            $offers = DB::table('crop_offers as o')->join('listings as l', 'l.id', '=', 'o.listing_id');
            $offers->where($farmer ? 'l.user_id' : 'o.provider_id', $id);
            $status = "CASE WHEN o.status='proposed' AND o.expires_at<=CURRENT_TIMESTAMP AND o.expires_at<l.expires_at THEN 'expired' WHEN o.status='proposed' AND l.expires_at<=CURRENT_TIMESTAMP THEN 'ended' WHEN o.status='proposed' AND o.expires_at<=CURRENT_TIMESTAMP THEN 'expired' ELSE o.status END";
            $data = ['statuses' => (object) $offers->selectRaw("$status AS effective,COUNT(*) AS n")->groupBy('effective')->pluck('n', 'effective')->all()];
        } elseif (! $farmer) {
            if ($section === 'discovery') {
                $data = ['eligible' => Listing::discoverable($actor)->where('category', 'crop')->count()];
            } elseif ($section === 'listings') {
                $data = ['statuses' => (object) $listings->selectRaw("CASE WHEN status IN ('active','paused','unavailable','partially_available') AND expires_at<=CURRENT_TIMESTAMP THEN 'expired' ELSE status END AS effective, COUNT(*) AS n")->groupBy('effective')->pluck('n', 'effective')->all()];
            } else {
                abort(403);
            }
        } elseif ($section === 'activities') {
            $v = $request->validate(['offset_minutes' => ['required', 'integer', 'between:-840,840']]);
            $today = now('UTC')->addMinutes((int) $v['offset_minutes'])->toDateString();
            $q = DB::table('activities')->whereIn('crop_cycle_id', $cycles)->whereIn('status', ['scheduled', 'postponed']);
            $data = ['due' => (clone $q)->where('planned_date', $today)->count(), 'overdue' => $q->where('planned_date', '<', $today)->count()];
        } elseif ($section === 'stock') {
            $r = DB::query()->fromSub($stock->quantities()->whereIn('h.crop_cycle_id', $cycles), 'q')->selectRaw('SUM(quantity_kg) harvested,SUM(lost) lost,SUM(reserved) reserved,SUM(sold) sold')->first();
            $data = $stock->balance($r->harvested ?? '0', $r->lost ?? '0', $r->reserved ?? '0', $r->sold ?? '0');
        } elseif ($section === 'budget') {
            $planned = DB::table('crop_cycles')->whereIn('id', $cycles)->selectRaw('SUM(budget_pkr) planned,COUNT(*)-COUNT(budget_pkr) missing')->first();
            $direct = DB::table('expenses')->whereIn('crop_cycle_id', clone $cycles)->where('is_shared', false)->select('status', 'amount_pkr');
            $shared = DB::table('expense_crop_shares as s')->join('expenses as e', 'e.id', '=', 's.expense_id')->whereIn('s.crop_cycle_id', $cycles)->select('e.status', 's.amount_pkr');
            $cost = DB::query()->fromSub($direct->unionAll($shared), 'attributed')->selectRaw('status,SUM(amount_pkr) amount')->groupBy('status')->pluck('amount', 'status');
            $data = ['planned_pkr' => $planned->planned === null ? null : SaleLedger::money($planned->planned), 'missing_plans' => (int) $planned->missing, 'actual_pkr' => SaleLedger::money($cost['actual'] ?? '0'), 'estimated_pkr' => SaleLedger::money($cost['estimated'] ?? '0')];
        } elseif ($section === 'enquiries') {
            $data = ['incoming' => DB::table('market_enquiries')->whereIn('listing_id', $listings->select('id'))->count()];
        } else {
            abort(404);
        }

        return response()->json(['data' => $data]);
    }
}
