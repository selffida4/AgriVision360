@extends('recovery-layout')
@section('title', 'Change administrator password')
@section('content')
    <form method="post" action="{{ route('admin.password.update') }}">
        @csrf
        <label>Current password <input name="current_password" type="password" autocomplete="current-password" required></label>
        @error('current_password') <p class="error" role="alert">{{ $message }}</p> @enderror
        <label>New password <input name="password" type="password" autocomplete="new-password" required></label>
        @error('password') <p class="error" role="alert">{{ $message }}</p> @enderror
        <label>Confirm password <input name="password_confirmation" type="password" autocomplete="new-password" required></label>
        <button type="submit">Change password</button>
    </form>
@endsection
