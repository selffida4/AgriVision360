<?php

namespace App\Services;

use App\Models\Listing;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ListingCategories
{
    public const FAMILIES=['crop','machinery_sales','machinery_rental','services'];

    public static function choose(Listing $listing,string $type,?int $id): int
    {
        $family=in_array($type,['labour','agricultural_services'],true)?'services':$type;
        $q=DB::table('listing_categories')->where('active',true)->where('family',$family)
            ->where(fn ($q) => $q->whereNull('legacy_key')->orWhere('legacy_key',$type));
        $id ??= $listing->category===$type ? $listing->listing_category_id : null;
        $chosen=($id?$q->where('id',$id):$q->where('legacy_key',$type))->lockForUpdate()->first();
        if (!$chosen) { throw ValidationException::withMessages(['listing_category_id'=>__('Choose an active category for this listing type.')]); }
        return $chosen->id;
    }

    public static function blockers(int $id): array
    {
        $listings=DB::table('listings')->where('listing_category_id',$id);
        return [
            'listings'=>(clone $listings)->where(fn ($q)=>$q->whereNull('moderation_state')->orWhere('moderation_state','!=','removed'))->whereIn('status',['active','partially_available','unavailable'])->where('expires_at','>',now())->count(),
            'offers'=>DB::table('crop_offers')->whereIn('listing_id',$listings->select('id'))->where(fn ($q)=>$q->where('status','accepted')->orWhere(fn ($q)=>$q->where('status','proposed')->where('expires_at','>',now())))->count(),
        ];
    }
}
