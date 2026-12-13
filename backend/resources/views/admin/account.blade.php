@extends('admin.layout',['title'=>'Account details'])
@section('content')<a class="back" href="{{ route('admin.users',request()->only('q','role','status','page')) }}">{{ __('Users') }}</a>
<section class="card stack"><h2><bdi>{{ $account->name }}</bdi> · #{{ $account->id }}</h2><p>{{ __($account->role) }} · {{ __($account->account_status) }}</p><p>{{ __('Joined') }} · {{ $account->created_at->toDateString() }}</p>
<p>{{ __('Registered phone') }} · <bdi>••••{{ substr($account->phone,-4) }}</bdi> · {{ __($account->email?'Email on file':'No registered email') }}</p>
<div class="actions"><a class="btn" href="{{ url('/admin/reports').'?target_type=user&target_id='.$account->id.'&state=all' }}">{{ __('Related reports') }} ({{ $reports }})</a><a class="btn" href="{{ url('/admin/settings/activity').'?target_type=user&target_id='.$account->id }}">{{ __('Activity log') }}</a></div>
<div class="actions">
@php($action=$account->isActive()?'suspend':'reinstate')
@include('admin.action-dialog',['key'=>$action,'label'=>$action,'url'=>route('admin.users.change',[$account->id,$action]),'target'=>$account->name,'effect'=>$account->isActive()?'Access will be revoked. Existing reservations are preserved.':'The user must sign in again. Independent restrictions remain.','hidden'=>['revision'=>$account->admin_revision]])
@if($account->isActive() && $account->email===null)
@include('admin.action-dialog',['key'=>'recover','label'=>'Assisted recovery','url'=>route('admin.users.change',[$account->id,'recover']),'target'=>$account->name,'phone'=>$account->phone,'effect'=>'Verify the account holder before issuing a temporary password.','hidden'=>['revision'=>$account->admin_revision]])
@else<p>{{ __($account->email?'Use registered email recovery.':'Recovery requires an active account.') }}</p>@endif</div></section>@endsection
