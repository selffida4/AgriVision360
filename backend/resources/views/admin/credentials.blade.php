@extends($changing && !auth()->user()->must_change_password?'admin.layout':'admin.auth-layout',['title'=>$changing?'Change password':'Administrator sign-in'])
@section('content')<form class="card portal-form" method="post" action="{{ route($changing?'admin.password.update':'admin.sign-in') }}">@csrf
@if($changing && auth()->user()->must_change_password)<p>{{ __('Change your initial password before continuing.') }}</p>@endif
@foreach(($changing?['current_password'=>'Current password','password'=>'New password','password_confirmation'=>'Confirm password']:['identifier'=>'Phone or email','password'=>'Password']) as $field=>$label)
<label for="{{ $field }}">{{ __($label) }}</label><input id="{{ $field }}" name="{{ $field }}" type="{{ $field==='identifier'?'text':'password' }}" autocomplete="{{ $field==='identifier'?'username':($changing && $field!=='current_password'?'new-password':'current-password') }}" required>
@error($field)<span class="error">{{ __($message) }}</span>@enderror
@endforeach
<button class="btn" type="button" data-password="password" aria-pressed="false">{{ __('Show password') }}</button>
<button class="btn primary">{{ __($changing?'Change password':'Sign in') }}</button></form>@endsection
