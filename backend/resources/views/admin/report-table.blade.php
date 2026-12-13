<div class="scroll-table"><table class="table"><thead><tr>
@foreach(['Report','Target type','Reason','Submitted','status','View'] as $label)<th scope="col">{{ __($label) }}</th>@endforeach
</tr></thead><tbody>
@foreach($records as $record)<tr>
<td data-label="{{ __('Report') }}">#{{ $record->id }}</td>
<td data-label="{{ __('Target type') }}">{{ __($record->target_type) }}</td>
<td data-label="{{ __('Reason') }}">{{ __($record->reason) }}</td>
<td data-label="{{ __('Submitted') }}"><x-portal-time :value="$record->created_at" /></td>
<td data-label="{{ __('status') }}"><span class="badge text-bg-light">{{ __($record->resolved_at??null?'resolved':'pending') }}</span></td>
<td><a class="btn" href="{{ route('admin.reports.show',['id'=>$record->id]+request()->only('q','state','target_type','target_id','page')) }}">{{ __('View') }}</a></td>
</tr>@endforeach
</tbody></table></div>
