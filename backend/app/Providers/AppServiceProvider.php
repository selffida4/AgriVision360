<?php

namespace App\Providers;

use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        RateLimiter::for('sign-in', fn (Request $request) => Limit::perMinute(8)->by($request->ip()));
        RateLimiter::for('registration', fn (Request $request) => Limit::perMinute(5)->by($request->ip()));
        RateLimiter::for('admin-actions', fn (Request $request) => [
            Limit::perMinute(15)->by('actor:'.$request->user()?->id),
            Limit::perMinute(5)->by('target:'.$request->route('id').':'.$request->route('action')),
        ]);
        RateLimiter::for('recovery', fn (Request $request) => Limit::perMinute(5)->by($request->ip()));
    }
}
