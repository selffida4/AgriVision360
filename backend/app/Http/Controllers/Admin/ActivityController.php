<?php

namespace App\Http\Controllers\Admin;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ActivityController
{
    private function entries()
    {
        // Project each audit source into the same safe columns; never select raw financial snapshots for the directory.
        $entries=DB::table('portal_events')->selectRaw("'portal' as origin,id,actor_id,action,target_type,target_id,reason,created_at,previous_state,result_state");
        foreach ([
            ['admin_activity_logs',"'credential',id,actor_id,action,'user',target_id,reason,created_at,null,null"],
            ['market_report_intakes',"'intake',id,actor_id,'report_intake','report',report_id,null,received_at,null,null"],
            ['sale_audits',"'sale',id,actor_id,action,'sale',sale_id,reason,created_at,null,null"],
            ['record_corrections',"'correction',id,actor_id,'correction',record_type,record_id,null,created_at,null,null"],
            ['crop_decisions',"'cycle',id,actor_id,action,'cycle',crop_cycle_id,reason,created_at,null,null"],
        ] as [$table,$projection]) { $entries->unionAll(DB::table($table)->selectRaw($projection)); }
        $success=DB::query()->fromSub($entries,'accepted')->selectRaw("accepted.*, 'recorded' as outcome");
        $success->unionAll(DB::table('portal_rejections')->selectRaw("'attempt',id,actor_id,action,target_type,target_id,null,created_at,null,null,outcome"));
        return DB::query()->fromSub($success,'events');
    }

    public function index(Request $request)
    {
        $v=$request->validate(['actor_id'=>'nullable|integer|min:1','target_id'=>'nullable|integer|min:1','action'=>'nullable|string|max:60',
            'target_type'=>'nullable|string|max:32','from'=>'nullable|date_format:Y-m-d','to'=>'nullable|date_format:Y-m-d','outcome'=>'nullable|in:recorded,denied,conflict']);
        $q=$this->entries();
        foreach (['actor_id','target_id','action','target_type','outcome'] as $field) {
            if (filled($v[$field]??null)) { $q->where($field,$v[$field]); }
        }
        if ($v['from']??null) { $q->whereDate('created_at','>=',$v['from']); }
        if ($v['to']??null) { $q->whereDate('created_at','<=',$v['to']); }
        $events=$q->orderByDesc('created_at')->orderBy('origin')->orderByDesc('id')->paginate(25)->withQueryString();
        return view('admin.activity',compact('events'));
    }

    public function show(string $origin,int $id)
    {
        $event=$this->entries()->where('origin',$origin)->where('id',$id)->firstOrFail();
        $figures=[];
        if (in_array($origin,['sale','correction'],true)) {
            $row=DB::table($origin==='sale'?'sale_audits':'record_corrections')->find($id,['before_values','after_values']);
            foreach (['before_values','after_values'] as $side) {
                $snapshot=json_decode($row->$side,true,flags:JSON_THROW_ON_ERROR);
                foreach (['quantity_kg'=>'kg','sold_kg'=>'kg','amount_pkr'=>'PKR','gross_pkr'=>'PKR','allocated_pkr'=>'PKR','net_pkr'=>'PKR','loss_kg'=>'kg'] as $key=>$unit) {
                    if (isset($snapshot[$key]) && is_numeric($snapshot[$key])) { $figures[$side][$key]=$snapshot[$key].' '.$unit; }
                }
            }
        }
        return view('admin.event',compact('event','figures'));
    }
}
