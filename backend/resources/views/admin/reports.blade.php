@extends('admin.layout',['title'=>'Moderation'])
@section('content')<nav class="actions mb-3">@foreach(['pending','resolved','all','moderated'] as $tab)<a class="btn {{ $state===$tab?'primary':'' }}" href="{{ route('admin.reports',['state'=>$tab]) }}">{{ __($tab) }}</a>@endforeach</nav>
<form class="card grid3 mb-3"><input type="hidden" name="state" value="{{ $state }}"><label>{{ __('Record ID') }}<input name="q" type="number" min="1" value="{{ request('q') }}"></label>
@if($state!=='moderated')<label>{{ __('Target type') }}<select name="target_type"><option value="">{{ __('All') }}</option>@foreach(['listing','offer','user'] as $type)<option @selected(request('target_type')===$type) value="{{ $type }}">{{ __($type) }}</option>@endforeach</select></label>@endif<button class="btn">{{ __('Filter') }}</button></form>
<section class="card stack">@forelse($rows as $row)@if($state==='moderated')<article><h2><bdi>{{ $row->title }}</bdi> #{{ $row->id }}</h2><p>{{ __($row->moderation_state) }} · {{ __($row->status) }}</p>
<a class="btn" href="{{ route('admin.reports.listing',$row->id) }}">{{ __('View') }}</a></article>
@else<a class="navitem" href="{{ route('admin.reports.show',$row->id) }}">#{{ $row->id }} · {{ __($row->target_type) }} · {{ __($row->reason) }} · <bdi>{{ $row->created_at }}</bdi> · {{ __($row->resolved_at?'resolved':'pending') }}</a>@endif
@empty<p>{{ __('No matching records') }}</p>@endforelse{{ $rows->links('pagination::bootstrap-5') }}</section>@endsection
