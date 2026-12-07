<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\AccountRequest;
use App\Http\Resources\UserResource;
use App\Models\ServiceCategory;
use App\Services\AuthService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class AuthController
{
    public function __construct(private readonly AuthService $auth) {}

    public function register(AccountRequest $request): JsonResponse
    {
        return response()->json(['data' => new UserResource($this->auth->saveAccount($request->validated()))], 201);
    }

    public function login(Request $request): JsonResponse
    {
        $data = $request->validate(['identifier' => 'required|string|max:254', 'password' => 'required|string|max:72']);
        $result = $this->auth->issueMobileToken($data['identifier'], $data['password']);

        if ($result === null) {
            return response()->json(['code' => 'invalid_credentials', 'message' => 'Invalid credentials.'], 401);
        }

        [$user, $token] = $result;
        return response()->json(['data' => ['user' => new UserResource($user), 'token' => $token]])
            ->header('Cache-Control', 'no-store');
    }

    public function me(Request $request): UserResource
    {
        return new UserResource($request->user()->load('serviceCategories'));
    }

    public function profile(AccountRequest $request): UserResource
    {
        return new UserResource($this->auth->saveAccount($request->validated(), $request->user()));
    }

    public function categories(): JsonResponse
    {
        return response()->json(['data' => ServiceCategory::where('is_active', true)->orderBy('key')->pluck('key')]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();
        return response()->json(['data' => null]);
    }

    public function requestReset(Request $request): JsonResponse
    {
        $data = $request->validate(['email' => 'required|email|max:254']);
        $this->auth->requestReset($data['email']);
        return response()->json(['data' => null]);
    }

    public function reset(Request $request): JsonResponse
    {
        $data = $request->validate(['token' => 'required|string|size:64', 'password' => AccountRequest::passwordRules()]);
        if (! $this->auth->resetPassword($data['token'], $data['password'])) {
            throw ValidationException::withMessages(['token' => 'The reset link is invalid or has expired.']);
        }
        return response()->json(['data' => null]);
    }

    public function changePassword(Request $request): JsonResponse
    {
        $data = $request->validate([
            'current_password' => 'required|string|max:72',
            'password' => AccountRequest::passwordRules(),
        ]);
        $this->auth->changePassword($request->user(), $data['current_password'], $data['password']);
        return response()->json(['data' => null]);
    }
}
