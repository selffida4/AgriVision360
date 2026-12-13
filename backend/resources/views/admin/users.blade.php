@extends('admin.layout',['title'=>'Users'])
@section('content')
<form class="card grid4 mb-3" method="get"><label>{{ __('Search') }}<input name="q" value="{{ request('q') }}"></label>
@foreach(['role'=>['farmer','service_provider'],'status'=>['active','suspended']] as $key=>$values)<label>{{ __($key) }}<select name="{{ $key }}"><option value="">{{ __('All') }}</option>@foreach($values as $v)<option value="{{ $v }}" @selected(request($key)===$v)>{{ __($v) }}</option>@endforeach</select></label>@endforeach<button class="btn">{{ __('Filter') }}</button></form>
<section class="card scroll-table"><p>{{ __('Results') }} · {{ $users->total() }}</p><table class="table"><thead><tr>@foreach(['Name','role','status','Joined','View'] as $v)<th>{{ __($v) }}</th>@endforeach</tr></thead><tbody>
@forelse($users as $row)<tr><td><bdi>{{ $row->name }}</bdi> #{{ $row->id }}</td><td>{{ __($row->role) }}</td><td>{{ __($row->account_status) }}</td><td>{{ $row->created_at->toDateString() }}</td><td><a href="{{ route('admin.users.show',['id'=>$row->id]+request()->only('q','role','status','page')) }}">{{ __('View') }}</a></td></tr>
@empty<tr><td colspan="5">{{ __('No matching records') }}</td></tr>@endforelse</tbody></table>{{ $users->links('pagination::bootstrap-5') }}</section>@endsection
