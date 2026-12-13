@extends('admin.layout',['title'=>'Settings'])
@section('content')<nav class="actions mb-3"><a class="btn primary" href="{{ route('admin.settings') }}">{{ __('Categories and rules') }}</a><a class="btn" href="{{ url('/admin/settings/activity') }}">{{ __('Activity log') }}</a></nav>
<form class="card actions mb-3"><label>{{ __('Search') }}<input name="q" value="{{ request('q') }}"></label><button class="btn">{{ __('Filter') }}</button></form>
<div class="card stack">@include('admin.category-dialog',['item'=>null])
@forelse($categories as $c)<article class="card"><h2><bdi>{{ $c->name_en }}</bdi> / <bdi>{{ $c->name_ur }}</bdi></h2><p>{{ __($c->family) }} · {{ __($c->active?'active':'inactive') }} · {{ __('Listings') }} {{ $c->uses }}</p><div class="actions">
@include('admin.category-dialog',['item'=>$c])
@php($action=$c->active?'deactivate':'activate')
@include('admin.action-dialog',['key'=>$action.$c->id,'label'=>$action,'effect'=>$c->active?'Existing live listings or offers block deactivation.':'Activation permits selection only.','hidden'=>['revision'=>$c->revision],'url'=>route('admin.settings.transition',[$c->id,$action]),'target'=>$c->name_en.' / '.$c->name_ur])</div></article>
@empty<p>{{ __('No matching records') }}</p>@endforelse{{ $categories->links('pagination::bootstrap-5') }}</div>
<section class="card mt-3 stack"><h2>{{ __('Fixed system rules') }}</h2>@foreach(['Currency'=>'PKR','Crop units'=>'1 maund = 40 kg','Precision'=>'Exact decimals · kg 0.001 · PKR 0.01','Offer validity'=>'24 hours maximum · manual 24 hours','Listing expiry'=>'30 days from first activation','Stale asking price'=>'14 days','Listing images'=>'5 × 2 MB · JPG / PNG / WebP','OTP and payments'=>'Excluded'] as $label=>$v)<p>{{ __($label) }} · {{ __($v) }}</p>@endforeach</section>@endsection
