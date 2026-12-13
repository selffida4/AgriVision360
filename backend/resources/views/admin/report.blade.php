@extends('admin.layout',['title'=>'Report review'])
@section('content')<a class="back" href="{{ route('admin.reports',request()->only('q','state','target_type','target_id','page')) }}">{{ __('Moderation') }}</a><div class="split">
<section class="card stack"><h2>{{ __('Report') }} #{{ $report->id }}</h2><p>{{ __('Allegation submitted for review') }} · {{ __($report->reason) }}</p><p><bdi>{{ $report->explanation }}</bdi></p><p>{{ __('Submitted') }} · <x-portal-time :value="$report->created_at" /> · {{ __('Reporter') }} #{{ $report->reporter_id }}</p>
@if($intake)<p>{{ __('Report intake') }} #{{ $intake->id }}</p>@endif
<h2>{{ __($report->target_type) }} #{{ $report->target_id }}</h2>
@if($listing)<strong><bdi>{{ $listing->title }}</bdi></strong><p>{{ __($listing->category) }} · {{ __($listing->moderation_state??$listing->status) }} · <bdi>{{ $listing->expires_at }}</bdi></p>
@if($report->target_type==='listing')<p>{{ __('Asking price') }} · {{ $listing->price_pkr!==null?'PKR '.$listing->price_pkr.' / '.__($listing->billing_unit):__('Unrecorded') }}</p>
@if($listing->harvest_id)<p>{{ __('Advertised') }} · {{ $listing->advertised_quantity }} {{ __($listing->quantity_unit) }} · {{ __('Available') }} · {{ $remaining }} kg</p>@endif @endif @endif
@if($offer)<p>{{ __($offer->source) }} · {{ __($offer->status) }} · {{ $offer->quantity }} {{ __($offer->unit) }} · PKR {{ $offer->price_pkr }} / {{ __($offer->price_basis) }} · <bdi>{{ $offer->expires_at }}</bdi></p>@endif
@if($account)<a href="{{ route('admin.users.show',$account->id) }}"><bdi>{{ $account->name }}</bdi> · {{ __($account->role) }} · {{ __($account->account_status) }}</a>@endif
@foreach($relatedListingReports as $linked)<a href="{{ route('admin.reports.show',$linked) }}">{{ __('Review listing evidence') }} #{{ $linked }}</a>@endforeach
@if(!$listing && !$account && !$offer)<p>{{ __('Target unavailable') }}</p>@endif
@forelse($images as $image)<button class="btn" data-dialog="photo-{{ $image }}">{{ __('View evidence') }} #{{ $image }}</button><dialog id="photo-{{ $image }}"><img style="max-width:100%" loading="lazy" src="{{ route('admin.reports.evidence',[$report->id,$image]) }}" alt="{{ __('Listing photograph') }}"><button type="button" data-close>{{ __('Close') }}</button></dialog>@empty<p>{{ __('No attachment') }}</p>@endforelse</section>
<section class="card stack"><h2>{{ __('Decision') }}</h2>@if($report->resolved_at)<p>{{ __($report->decision) }} · <bdi>{{ $report->resolved_at }}</bdi></p>@endif
@if($actions)<div class="portal-form" data-decision>
<label>{{ __('Choose action') }}<select id="decision-choice"><option value="">{{ __('Select an applicable action') }}</option>@foreach($actions as $key)<option value="{{ $key }}">{{ __($key) }}</option>@endforeach</select></label>
<label>{{ __('Reason') }}<textarea id="decision-reason" maxlength="255"></textarea></label>
<button type="button" class="btn primary" data-review-decision disabled>{{ __('Review decision') }}</button></div>@endif
@foreach($actions as $action)
@include('admin.action-dialog',['key'=>$action,'label'=>$action,'url'=>route('admin.reports.decide',$report->id),'target'=>in_array($action,['suspend','reinstate'])?$account->name:($listing->title??'#'.$report->target_id),'effect'=>['dismiss'=>'Close the allegation without a penalty.','remove'=>'Outstanding proposals end. Accepted reservations remain.','hide'=>'Hide the listing and block new interactions.','restore_listing'=>'Independent restrictions remain. Ended offers stay ended.','suspend'=>'Access will be revoked. Existing reservations are preserved.','reinstate'=>'The user must sign in again. Independent restrictions remain.'][$action],'hidden'=>['stamp'=>$stamp,'action'=>$action]])
@endforeach
@foreach($history as $event)<p>#{{ $event->id }} · {{ __($event->action) }} · <bdi>{{ $event->reason }}</bdi> · {{ $event->created_at }}</p>@endforeach</section></div>@endsection
