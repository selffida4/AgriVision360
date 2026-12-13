@extends('admin.layout',['title'=>'Overview'])
@section('content')
<section class="grid4">@foreach($metrics as $label=>$value)<article class="card metric"><span class="lab">{{ __($label) }}</span><strong class="number">{{ $value ?? __('Unavailable') }}</strong>@if($value===null)<a href="{{ route('admin.overview') }}">{{ __('Retry') }}</a>@endif</article>@endforeach</section>
<section class="card mt-3"><div class="cardhead"><h2>{{ __('Latest pending reports') }}</h2><a href="{{ url('/admin/reports') }}">{{ __('View all') }}</a></div>
@if($reports===null)<a href="{{ route('admin.overview') }}">{{ __('Unavailable') }} · {{ __('Retry') }}</a>@else
@forelse($reports as $report)<a class="navitem" href="{{ url('/admin/reports/'.$report->id) }}">#{{ $report->id }} · {{ __($report->target_type) }} · {{ __($report->reason) }} · <bdi>{{ $report->created_at }}</bdi></a>@empty<p>{{ __('No pending reports.') }}</p>@endforelse @endif</section>
<section class="card mt-3"><h2>{{ __('Shortcuts') }}</h2><div class="actions mt-3">@foreach(['users'=>'Find user','reports'=>'Review reports','knowledge/create'=>'New article','settings/activity'=>'Activity log'] as $path=>$label)<a class="btn" href="{{ url('/admin/'.$path) }}">{{ __($label) }}</a>@endforeach</div></section>
@endsection
