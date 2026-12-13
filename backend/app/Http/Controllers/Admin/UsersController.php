<?php

namespace App\Http\Controllers\Admin;

use App\Models\User;
use App\Services\AdminAccounts;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class UsersController
{
    public function index(Request $request)
    {
        $filter = $request->validate(['q'=>'nullable|string|max:254','role'=>'nullable|in:farmer,service_provider','status'=>'nullable|in:active,suspended']);
        $users = User::whereIn('role',[User::FARMER,User::PROVIDER])
            ->when($filter['q']??null,fn ($q,$term) => $q->where(fn ($s) => $s->where('name','like',"%$term%")->orWhere('phone',$term)->orWhere('email',$term)))
            ->when($filter['role']??null,fn ($q,$v) => $q->where('role',$v))
            ->when($filter['status']??null,fn ($q,$v) => $q->where('account_status',$v))
            ->orderByDesc('id')->paginate(20,['id','name','role','account_status','created_at'])->withQueryString();
        return view('admin.users',compact('users'));
    }

    public function show(int $id)
    {
        abort_if(auth()->id()===$id,403);
        $account = User::whereIn('role',[User::FARMER,User::PROVIDER])->findOrFail($id);
        $reports = DB::table('market_reports')->where(['target_type'=>'user','target_id'=>$id])->count();
        return view('admin.account',compact('account','reports'));
    }

    public function change(Request $request, int $id, string $action, AdminAccounts $accounts)
    {
        $rules = ['reason'=>'required|string|max:255','confirm'=>'accepted','revision'=>'required|integer|min:0'];
        if ($action === 'recover') { $rules['verified']='accepted'; }
        $input = $request->validate($rules);
        [$event,$temporary] = $accounts->change($request->user(),$id,$action,$input['reason'],(int)$input['revision']);
        if ($temporary !== null) {
            return response()->view('admin.one-time',compact('temporary','id','event'))->header('Cache-Control','private, no-store');
        }
        return redirect()->route('admin.users.show',$id)->with('success','Action recorded')->with('event',$event);
    }
}
