@extends('recovery-layout')
@section('title', 'Reset password')
@section('content')
    @if ($completed)
        <p role="status">Your password has been changed. Return to the app and sign in.</p>
    @else
        <p id="reset-link-error" role="alert" {{ $message ? '' : 'hidden' }}>{{ $message ?? 'Open the reset link from your email or request a new one.' }}</p>
        <form method="post" id="reset-form" action="{{ route('password.reset') }}" hidden>
            @csrf
            <input type="hidden" name="token" id="reset-token">
            <label>New password <input name="password" type="password" autocomplete="new-password" required></label>
            <label>Confirm password <input name="password_confirmation" type="password" autocomplete="new-password" required></label>
            <button type="submit">Reset password</button>
        </form>
        <script>
            const token = window.location.hash.slice(1);
            if (/^[A-Za-z0-9]{64}$/.test(token)) {
                const form = document.getElementById('reset-form');
                document.getElementById('reset-token').value = token;
                form.action += '#' + token;
                form.hidden = false;
            } else {
                document.getElementById('reset-link-error').hidden = false;
            }
        </script>
    @endif
@endsection
