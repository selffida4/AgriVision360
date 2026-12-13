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
        $target = match ($request->route()?->getName()) {
            'admin.users.change' => 'user', 'admin.reports.decide' => 'report', 'admin.reports.restore' => 'listing',
            'admin.knowledge.save', 'admin.knowledge.transition' => 'article',
            'admin.settings.save', 'admin.settings.transition' => 'category', default => null,
        };
        if ($target && $request->isMethod('POST') && in_array($response->getStatusCode(), [403, 409], true)
            && $request->user()?->role === \App\Models\User::ADMIN && $request->user()->isActive()) {
            \Illuminate\Support\Facades\DB::table('portal_rejections')->insert([
                'actor_id' => $request->user()->id, 'target_id' => $request->route('id'), 'target_type' => $target,
                'action' => $request->route()->getName(), 'created_at' => now(),
                'outcome' => $response->getStatusCode() === 409 ? 'conflict' : 'denied',
            ]);
        }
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
