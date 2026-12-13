@extends('admin.layout',['title'=>'Knowledge'])
@section('content')<form class="card grid3 mb-3">
@foreach(['q'=>'Search','topic'=>'Topic','crop'=>'Crop'] as $key=>$label)<label>{{ __($label) }}<input name="{{ $key }}" value="{{ request($key) }}"></label>@endforeach
@foreach(['language'=>['en','ur'],'status'=>['draft','reviewed','published','unpublished','retired']] as $key=>$values)<label>{{ __($key) }}<select name="{{ $key }}"><option value="">{{ __('All') }}</option>@foreach($values as $v)<option value="{{ $v }}" @selected(request($key)===$v)>{{ __($v) }}</option>@endforeach</select></label>@endforeach<button class="btn">{{ __('Filter') }}</button></form>
<a class="btn primary mb-3" href="{{ route('admin.knowledge.create') }}">{{ __('New article') }}</a>
<section class="card scroll-table"><table class="table"><thead><tr>@foreach(['Title','Crop','Topic','language','status','Review date'] as $label)<th scope="col">{{ __($label) }}</th>@endforeach</tr></thead><tbody>
@forelse($articles as $a)<tr><td data-label="{{ __('Title') }}"><a href="{{ route('admin.knowledge.edit',$a->id) }}"><bdi>{{ $a->title }}</bdi></a></td>
@foreach(['crop'=>'Crop','topic'=>'Topic','language'=>'language','status'=>'status'] as $key=>$label)<td data-label="{{ __($label) }}">{{ in_array($key,['crop','topic']) ? $a->$key : __($a->$key) }}</td>@endforeach
<td data-label="{{ __('Review date') }}">@if($a->review_date)<x-portal-time :value="$a->review_date" :date-only="true" />@else{{ __('Unreviewed') }}@endif</td></tr>
@empty<tr><td colspan="6">{{ __('No matching records') }}</td></tr>@endforelse</tbody></table>{{ $articles->links('pagination::bootstrap-5') }}</section>@endsection
