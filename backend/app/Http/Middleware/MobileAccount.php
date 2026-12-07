<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class MobileAccount
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();
        abort_unless($user->isActive(), 401);
        abort_unless($user->isMobileUser(), 403);

        if ($user->must_change_password &&
            ! $request->routeIs('mobile.me', 'mobile.password.change', 'mobile.logout')) {
            return response()->json(['code' => 'password_change_required'], 403);
        }

        return $next($request);
    }
}
