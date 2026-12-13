<?php

namespace App\Http\Controllers\Admin;

use App\Services\ListingCategories;
use App\Services\PortalAudit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class CategoriesController
{
    public function index(Request $request)
    {
        $q=$request->validate(['q'=>'nullable|string|max:100'])['q']??null;
        $categories=DB::table('listing_categories')->select('listing_categories.*')->selectSub(
            DB::table('listings')->selectRaw('count(*)')->whereColumn('listing_category_id','listing_categories.id'),'uses')
            ->when($q,fn ($s,$v)=>$s->where(fn ($f)=>$f->where('name_en','like',"%$v%")->orWhere('name_ur','like',"%$v%")))
            ->orderBy('id')->paginate(20)->withQueryString();
        return view('admin.settings',compact('categories'));
    }

    public function save(Request $request,?int $id=null)
    {
        $rules=['name_en'=>['required','string','max:100',Rule::unique('listing_categories','name_en')->ignore($id)],
            'name_ur'=>['required','string','max:100',Rule::unique('listing_categories')->ignore($id)],
            'family'=>$id?'prohibited':['required',Rule::in(ListingCategories::FAMILIES)],'active'=>$id?'prohibited':'required|boolean',
            'revision'=>$id?'required|integer|min:0':'prohibited'];
        $v=$request->validate($rules);
        $event=DB::transaction(function () use ($request,$id,$v) {
            if ($id) {
                $row=DB::table('listing_categories')->lockForUpdate()->where('id',$id)->firstOrFail();
                abort_unless($row->revision==$v['revision'],409);
                DB::table('listing_categories')->where('id',$id)->update(['name_en'=>$v['name_en'],'name_ur'=>$v['name_ur'],'revision'=>$row->revision+1]);
                $action='category_updated';
            } else {
                $id=DB::table('listing_categories')->insertGetId($v);
                $action='category_created';
            }
            return PortalAudit::record($request->user(),$action,'category',$id);
        },3);
        return redirect()->route('admin.settings')->with('success','Action recorded')->with('event',$event);
    }

    public function transition(Request $request,int $id,string $action)
    {
        $v=$request->validate(['revision'=>'required|integer|min:0','reason'=>'required|string|max:255','confirm'=>'accepted']);
        $event=DB::transaction(function () use ($request,$id,$action,$v) {
            $row=DB::table('listing_categories')->lockForUpdate()->where('id',$id)->firstOrFail();
            $active=$action==='activate';
            abort_if($row->revision!=$v['revision'] || $active===(bool)$row->active,409);
            if (!$active) {
                $blocked=ListingCategories::blockers($id);
                if (array_sum($blocked)) { throw ValidationException::withMessages(['category'=>__('Live listings: :listings. Open offers: :offers.',$blocked)]); }
            }
            DB::table('listing_categories')->where('id',$id)->update(['active'=>$active,'revision'=>$row->revision+1]);
            return PortalAudit::record($request->user(),$action,'category',$id,$v['reason'],$row->active?'active':'inactive',$active?'active':'inactive');
        },3);
        return redirect()->route('admin.settings')->with('success','Action recorded')->with('event',$event);
    }
}
