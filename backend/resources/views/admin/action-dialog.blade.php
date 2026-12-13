<button type="button" class="btn" data-dialog="dlg-{{ $key }}">{{ __($label) }}</button>
<dialog id="dlg-{{ $key }}" aria-labelledby="caption-{{ $key }}"><form class="portal-form" method="post" action="{{ $url }}">@csrf
<h2 id="caption-{{ $key }}">{{ __($label) }}</h2><p>{{ $target }}</p><p>{{ __($effect) }}</p>
@foreach($hidden as $field=>$v)<input type="hidden" name="{{ $field }}" value="{{ $v }}">@endforeach
@if(isset($phone))<p>{{ __('Registered phone') }} · <bdi>{{ $phone }}</bdi></p><label><span><input type="checkbox" name="verified" value="1" required> {{ __('I verified the registered phone by direct contact.') }}</span></label>@endif
<label>{{ __('Reason') }}<textarea name="reason" maxlength="255" required></textarea></label>
<label><span><input type="checkbox" name="confirm" value="1" required> {{ __('I confirm this action.') }}</span></label>
<div class="actions"><button class="btn" type="button" data-close>{{ __('Cancel') }}</button><button class="btn primary">{{ __('Confirm') }}</button></div></form></dialog>
