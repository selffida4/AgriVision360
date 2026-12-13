@extends('admin.layout',['title'=>'Knowledge'])
@section('content')<form class="card grid3 mb-3">
@foreach(['q'=>'Search','topic'=>'Topic','crop'=>'Crop'] as $key=>$label)<label>{{ __($label) }}<input name="{{ $key }}" value="{{ request($key) }}"></label>@endforeach
@foreach(['language'=>['en','ur'],'status'=>['draft','reviewed','published','unpublished','retired']] as $key=>$values)<label>{{ __($key) }}<select name="{{ $key }}"><option value="">{{ __('All') }}</option>@foreach($values as $v)<option value="{{ $v }}" @selected(request($key)===$v)>{{ __($v) }}</option>@endforeach</select></label>@endforeach<button class="btn">{{ __('Filter') }}</button></form>
<a class="btn primary mb-3" href="{{ route('admin.knowledge.create') }}">{{ __('New article') }}</a>
<section class="card stack">@forelse($articles as $a)<article><a href="{{ route('admin.knowledge.edit',$a->id) }}"><bdi>{{ $a->title }}</bdi></a><p>{{ $a->crop }} · {{ $a->topic }} · {{ __($a->language) }} · {{ __($a->status) }} · {{ $a->review_date??__('Unreviewed') }}</p></article>
@empty<p>{{ __('No matching records') }}</p>@endforelse{{ $articles->links('pagination::bootstrap-5') }}</section>@endsection
