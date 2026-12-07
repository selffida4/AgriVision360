@extends('recovery-layout')
@section('title', 'Administrator sign-in')
@section('content')
    <form method="post" action="{{ route('admin.sign-in') }}">
        @csrf
        <label>Phone or email <input name="identifier" autocomplete="username" required></label>
        <label>Password <input name="password" type="password" autocomplete="current-password" required></label>
        @error('identifier') <p class="error" role="alert">{{ $message }}</p> @enderror
        @error('password') <p class="error" role="alert">{{ $message }}</p> @enderror
        <button type="submit">Sign in</button>
    </form>
@endsection
