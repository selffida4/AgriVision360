<?php

namespace App\Http\Controllers;

use App\Http\Requests\AccountRequest;
use App\Services\AuthService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\ValidationException;

class RecoveryController
{
    public function __construct(private readonly AuthService $auth) {}

    public function resetForm()
    {
        return $this->renderReset(false);
    }

    public function reset(Request $request)
    {
        $check = Validator::make($request->all(), [
            'token' => 'required|string|regex:/^[A-Za-z0-9]{64}$/D',
            'password' => AccountRequest::passwordRules(),
        ]);
        if ($check->fails()) {
            return $this->renderReset(false, $check->errors()->first('token') ?: $check->errors()->first('password'), 422);
        }
        $data = $check->validated();
        if (! $this->auth->resetPassword($data['token'], $data['password'])) {
            return $this->renderReset(false, 'This reset link is invalid or has expired.', 422);
        }
        return $this->renderReset(true);
    }

    private function renderReset(bool $completed, ?string $message = null, int $status = 200)
    {
        return response()->view('password-reset', compact('completed', 'message'), $status)
            ->header('Cache-Control', 'no-store')->header('Referrer-Policy', 'no-referrer');
    }

    public function adminLogin(Request $request)
    {
        $data = $request->validate(['identifier' => 'required|string|max:254', 'password' => 'required|string|max:72']);
        $admin = $this->auth->authenticate($data['identifier'], $data['password'], false);
        if ($admin === null) {
            throw ValidationException::withMessages(['identifier' => __('Invalid credentials.')]);
        }
        Auth::login($admin);
        $request->session()->regenerate();
        $request->session()->put('password_hash_web', Auth::guard('web')->hashPasswordForCookie($admin->getAuthPassword()));

        return redirect()->route($admin->must_change_password ? 'admin.password' : 'admin.overview');
    }

    public function adminLogout(Request $request)
    {
        Auth::logout();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('admin.login');
    }

    public function changeAdminPassword(Request $request)
    {
        $data = $request->validate([
            'current_password' => 'required|string|max:72',
            'password' => AccountRequest::passwordRules(),
        ]);
        $this->auth->changePassword($request->user(), $data['current_password'], $data['password']);

        return $this->adminLogout($request);
    }

    public function assistedReset(Request $request)
    {
        $data = $request->validate(['phone' => 'required|string|max:40', 'verified' => 'accepted']);
        $temporary = $this->auth->assistedReset($request->user(), $data['phone']);
        if ($temporary === null) {
            throw ValidationException::withMessages(['phone' => 'No eligible account without email matches that number.']);
        }

        return response()->view('admin.recovery', ['temporary' => $temporary])
            ->header('Cache-Control', 'no-store')->header('Referrer-Policy', 'no-referrer');
    }
}
