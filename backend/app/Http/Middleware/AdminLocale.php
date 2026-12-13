<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;

class AdminLocale
{
    public function handle(Request $request, Closure $next)
    {
        app()->setLocale($request->session()->get('admin_locale') === 'ur' ? 'ur' : 'en');
        $response = $next($request);
        if ($request->header('X-Portal-Form')==='1' && $response instanceof \Illuminate\Http\RedirectResponse) {
            $response=response()->json(['redirect'=>$response->getTargetUrl()]);
        }
        $response->headers->set('Cache-Control', 'private, no-store');
        $response->headers->set('Referrer-Policy', 'no-referrer');
        $response->headers->set('X-Content-Type-Options', 'nosniff');
        $response->headers->set('X-Frame-Options', 'DENY');
        return $response;
    }
}
