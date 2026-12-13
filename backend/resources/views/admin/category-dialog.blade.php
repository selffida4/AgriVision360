<button class="btn" data-dialog="category-{{ $item->id??'new' }}">{{ __($item?'Edit category':'Create category') }}</button>
<dialog id="category-{{ $item->id??'new' }}"><form class="portal-form" action="{{ route('admin.settings.save',$item?[$item->id]:[]) }}" method="post">@csrf<h2>{{ __($item?'Edit category':'Create category') }}</h2>
@foreach(['name_en'=>'English name','name_ur'=>'Urdu name'] as $k=>$label)<label>{{ __($label) }}<input maxlength="100" dir="auto" required name="{{ $k }}" value="{{ $item->$k??'' }}"></label>@endforeach
@if($item)<p>{{ __($item->family) }}</p><input type="hidden" name="revision" value="{{ $item->revision }}">@else<label>{{ __('Family') }}<select name="family">@foreach(\App\Services\ListingCategories::FAMILIES as $family)<option value="{{ $family }}">{{ __($family) }}</option>@endforeach</select></label>
<label>{{ __('status') }}<select name="active"><option value="1">{{ __('active') }}</option><option value="0">{{ __('inactive') }}</option></select></label>@endif
<div class="actions"><button class="btn" type="button" data-close>{{ __('Cancel') }}</button><button class="btn primary">{{ __('Save') }}</button></div></form></dialog>
