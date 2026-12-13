@extends('admin.layout',['title'=>'Audit event'])
@section('content')<a class="back" href="{{ route('admin.settings.activity') }}">{{ __('Activity log') }}</a><article class="card stack">
<h2>{{ __($event->action) }} · <bdi>{{ $event->origin }}-{{ $event->id }}</bdi></h2><p>{{ __('Actor ID') }} #{{ $event->actor_id }} · {{ __($event->target_type) }} #{{ $event->target_id }} · <bdi>{{ $event->created_at }}</bdi></p><p>{{ __('Outcome') }} · {{ __(ucfirst($event->outcome)) }}</p>
@if($event->reason)<p>{{ __('Reason') }} · <bdi>{{ $event->reason }}</bdi></p>@endif
@foreach(['previous_state','result_state'] as $key)@if($event->$key)<p>{{ __($key) }} · {{ __($event->$key) }}</p>@endif @endforeach
@foreach($figures as $side=>$values)<h2>{{ __($side) }}</h2>@foreach($values as $key=>$value)<p>{{ __($key) }} · <bdi>{{ $value }}</bdi></p>@endforeach @endforeach</article>@endsection
