<?php

namespace App\Services;

use App\Models\User;
use DomainException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

final class AccountRetention
{
    private const MASK = 'Anonymized';

    // Null preview means read-only. The second pass locks and checks eligibility again.
    public function review(int $id, int $admin, ?array $preview = null): array
    {
        $result = DB::transaction(function () use ($id, $admin, $preview) {
            $actor = User::where('role', User::ADMIN)->where('account_status', 'active')
                ->where('must_change_password', false)->lockForUpdate()->find($admin);
            $user = User::lockForUpdate()->find($id);
            if (!$actor || !$user?->isMobileUser() || !in_array($user->account_status, ['active', 'suspended'], true)) {
                throw new DomainException('An active Admin and an eligible mobile account are required.');
            }
            $owned = fn ($table) => DB::table($table)->where('user_id', $id);
            $ids = fn ($query) => $query->orderBy('id')->lockForUpdate()->pluck('id');
            $farms = $ids($owned('farms'));
            $fields = $ids(DB::table('fields')->whereIn('farm_id', $farms));
            $cycles = $ids(DB::table('crop_cycles')->whereIn('field_id', $fields));
            $crop = fn ($table) => DB::table($table)->whereIn('crop_cycle_id', $cycles);
            $harvests = $ids($crop('harvests'));
            $listings = $ids($owned('listings'));
            $offers = $ids(DB::table('crop_offers')->where('provider_id', $id)->orWhereIn('listing_id', $listings));
            $sales = $ids(DB::table('sales')->where('farmer_id', $id)->orWhereIn('offer_id', $offers));
            $enquiries = $ids(DB::table('market_enquiries')->where('sender_id', $id)->orWhereIn('listing_id', $listings));
            $related = fn ($q) => $q->where(fn ($q) => $q->where('target_type', 'user')->where('target_id', $id))
                ->orWhere(fn ($q) => $q->where('target_type', 'listing')->whereIn('target_id', $listings))
                ->orWhere(fn ($q) => $q->where('target_type', 'offer')->whereIn('target_id', $offers));
            $reports = $ids(DB::table('market_reports')->where('reporter_id', $id)->orWhere($related));
            $rows = fn ($table, $keys) => DB::table($table)->whereIn('id', $keys);
            $blocks = [
                'unfinished cycles' => $rows('crop_cycles', $cycles)->whereNotIn('status', ['completed','archived']),
                'unresolved listings' => $rows('listings', $listings)->whereNotIn('status', ['closed','expired','draft']),
                'live proposals or reservations' => $rows('crop_offers', $offers)->whereIn('status', ['proposed','accepted']),
                'open enquiries' => $rows('market_enquiries', $enquiries)->where('status','!=','closed'),
                'unresolved reports' => $rows('market_reports', $reports)->whereNull('resolved_at'),
            ];
            foreach ($blocks as $label => $query) {
                if ($query->lockForUpdate()->first()) {
                    throw new DomainException("Resolve $label before anonymization.");
                }
            }
            $photos = DB::table('listing_images')->whereIn('listing_id', $listings)->lockForUpdate()->pluck('path','id');
            $counts = array_map(fn ($group) => $group->count(), compact('farms','fields','cycles','harvests','listings','offers','sales','enquiries','reports','photos'));
            $counts['expenses'] = $crop('expenses')->count();
            $counts['tokens'] = $user->tokens()->count();
            if ($preview === null) {
                return $counts;
            }
            if ($counts !== $preview) {
                throw new DomainException('The preview changed. Start again.');
            }
            $before = $user->account_status;
            $user->tokens()->delete();
            foreach (['service_category_user','password_reset_tokens','listing_favourites','recommendation_dismissals'] as $table) {
                $owned($table)->delete();
            }
            $user->forceFill(['name'=>self::MASK, 'email'=>null, 'phone'=>'anon'.bin2hex(random_bytes(6)),
                'account_status'=>'anonymized', 'contact_visibility'=>'hidden', 'district_or_service_area'=>null,
                'password'=>bcrypt(Str::random(48)), 'remember_token'=>null, 'must_change_password'=>false,
                'preferred_language'=>'en', 'admin_revision'=>$user->admin_revision+1])->save();
            $owned('farms')->update(['name'=>self::MASK, 'location'=>self::MASK]);
            $rows('fields', $fields)->update(['name'=>self::MASK, 'location'=>self::MASK, 'soil_notes'=>null, 'water_notes'=>null]);
            $rows('crop_cycles', $cycles)->update(['crop'=>self::MASK, 'season'=>self::MASK, 'variety'=>null]);
            $crop('activities')->update(['description'=>self::MASK]);
            $crop('expenses')->update(['description'=>self::MASK]);
            $crop('harvests')->update(['grade'=>self::MASK, 'notes'=>self::MASK]);
            DB::table('harvest_losses')->whereIn('harvest_id',$harvests)->update(['details'=>self::MASK]);
            $owned('listings')->update(['title'=>self::MASK, 'description'=>null, 'location'=>self::MASK,'availability'=>null]);
            $rows('listing_images', $photos->keys())->delete();
            $rows('market_enquiries', $enquiries)->update(['message'=>self::MASK,'response'=>self::MASK]);
            $rows('market_reports', $reports)->update(['explanation'=>null]);
            $rows('crop_offers', $offers)->update(['buyer_name'=>null,'buyer_contact'=>null]);
            $rows('sales', $sales)->update(['buyer'=>self::MASK]);
            DB::table('sales')->where('farmer_id',$id)->whereNotNull('missing_costs')->update(['missing_costs'=>self::MASK]);
            $this->redact($rows('sales', $sales), ['receipt']);
            $this->redact(DB::table('record_corrections')->where('actor_id',$id), ['before_values','after_values']);
            $this->redact(DB::table('sale_audits')->whereIn('sale_id',$sales), ['before_values','after_values'], true);
            $this->redact($crop('crop_decisions'), ['context'], true);
            DB::table('portal_events')->where($related)->orWhereIn('report_id',$reports)->update(['reason'=>self::MASK]);
            DB::table('admin_activity_logs')->where('target_id',$id)->update(['reason'=>self::MASK]);
            PortalAudit::record($actor, 'anonymize', 'user', $id, 'Operator confirmed account anonymization',
                $before, 'anonymized');
            return $photos;
        }, 3);
        if ($preview === null) {
            return $result;
        }
        // Never erase a file on a rolled-back database operation.
        return $result->reject(fn ($path) => Storage::disk('local')->delete($path))->keys()->all();
    }

    private function redact($query, array $columns, bool $reason = false): void
    {
        foreach ($query->lockForUpdate()->get() as $row) {
            $update = [];
            if ($reason && $row->reason !== null) {
                $update['reason'] = self::MASK;
            }
            foreach ($columns as $column) {
                if ($row->$column === null) {
                    continue;
                }
                $value = json_decode($row->$column, false, 512, JSON_THROW_ON_ERROR);
                $this->scrub($value);
                $update[$column] = json_encode($value, JSON_THROW_ON_ERROR);
            }
            if ($update) {
                DB::table($query->from)->where('id', $row->id)->update($update);
            }
        }
    }

    private function scrub(&$value): void
    {
        if (!is_array($value) && !is_object($value)) {
            return;
        }
        foreach ($value as $key => &$item) {
            if (is_string($item) && preg_match('/name|phone|email|contact|buyer|description|notes?|details|reason|missing_costs|location|grade|crop$|title|variety|season/i', (string) $key)) {
                $item = self::MASK;
            } else {
                $this->scrub($item);
            }
        }
    }
}
