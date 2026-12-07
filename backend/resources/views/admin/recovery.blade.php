@extends('recovery-layout')
@section('title', 'Assisted password recovery')
@section('content')
    <p>Contact the user directly and verify their registered phone number before resetting an account without email.</p>
    @isset($temporary)
        <p>Share this temporary password directly with the verified user. They must change it at first sign-in.</p>
        <output aria-label="Temporary password">{{ $temporary }}</output>
    @endisset
    <form method="post" action="{{ route('admin.recovery.create') }}">
        @csrf
        <label>Registered phone number <input name="phone" type="tel" autocomplete="off" required></label>
        @error('phone') <p class="error" role="alert">{{ $message }}</p> @enderror
        <label><span><input name="verified" type="checkbox" value="yes" required> I verified the registered phone through direct contact.</span></label>
        @error('verified') <p class="error" role="alert">{{ $message }}</p> @enderror
        <button type="submit">Generate temporary password</button>
    </form>
    <form method="post" action="{{ route('admin.logout') }}">@csrf<button type="submit">Sign out</button></form>
@endsection
