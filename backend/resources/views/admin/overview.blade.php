@extends('admin.layout',['title'=>'Overview'])
@section('content')
<section class="grid4">@foreach($metrics as $label=>$value)<article class="card metric"><span class="tileicon"><svg class="icon" aria-hidden="true"><use href="{{ asset('admin-assets/navigation.svg') }}#{{ ['users','users','reports','knowledge'][$loop->index] }}"></use></svg></span><span class="lab">{{ __($label) }}</span><strong class="number">{{ $value ?? __('Unavailable') }}</strong>@if($value===null)<a href="{{ route('admin.overview') }}">{{ __('Retry') }}</a>@endif</article>@endforeach</section>
<section class="card mt-3"><div class="cardhead"><h2>{{ __('Latest pending reports') }}</h2><a href="{{ url('/admin/reports') }}">{{ __('View all') }}</a></div>
@if($reports===null)<a href="{{ route('admin.overview') }}">{{ __('Unavailable') }} · {{ __('Retry') }}</a>@else
@if($reports->isEmpty())<p>{{ __('No pending reports.') }}</p>@else @include('admin.report-table',['records'=>$reports]) @endif @endif</section>
<section class="card mt-3"><h2>{{ __('Shortcuts') }}</h2><div class="actions mt-3">@foreach(['users'=>'Find user','reports'=>'Review reports','knowledge/create'=>'New article','settings/activity'=>'Activity log'] as $path=>$label)<a class="btn" href="{{ url('/admin/'.$path) }}">{{ __($label) }}</a>@endforeach</div></section>
@endsection
