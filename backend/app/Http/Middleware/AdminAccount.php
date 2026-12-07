<?php

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class AdminAccount
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();
        if ($user === null) {
            return redirect()->route('admin.login');
        }
        abort_unless($user->role === User::ADMIN && $user->isActive(), 403);

        if ($user->must_change_password && ! $request->routeIs('admin.password', 'admin.password.update', 'admin.logout')) {
            return redirect()->route('admin.password');
        }

        return $next($request);
    }
}
