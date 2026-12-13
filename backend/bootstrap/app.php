<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
        apiPrefix: 'api/v1',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->web(replace: [
            \Illuminate\Foundation\Http\Middleware\PreventRequestForgery::class => \App\Http\Middleware\PortalRequestForgery::class,
        ]);
        $middleware->redirectGuestsTo(fn () => route('admin.login'));
        $middleware->alias([
            'mobile.account' => \App\Http\Middleware\MobileAccount::class,
            'admin.account' => \App\Http\Middleware\AdminAccount::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->render(function (Throwable $error, Request $request) {
            if ($request->is('admin', 'admin/*')) {
                app()->setLocale('en');
            }
            return null;
        });
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request, Throwable $error): bool => $request->is('api/*') || $request->expectsJson(),
        );
        $exceptions->dontFlash(['token', 'identifier', 'temporary_password']);
        $exceptions->render(function (\Symfony\Component\HttpKernel\Exception\HttpExceptionInterface $error, Request $request) {
            if (!$request->is('admin','admin/*') || $request->expectsJson()) { return null; }
            $status=$error->getStatusCode();
            $heading=match ($status) {403=>'Access denied',404=>'Record unavailable',409=>'Record changed',419=>'Session expired',429=>'Too many requests',503=>'Service unavailable',default=>null};
            if (!$heading) { return null; }
            $backToLogin=in_array($status,[403,419,429],true) || !auth()->check();
            $destination=$backToLogin ? route('admin.login') : route('admin.overview');
            $link=$backToLogin?'Sign in':'Return to overview';
            $detail=$status===409?'Refresh the current record before deciding again.':($backToLogin?'Sign in to continue.':'Retry');
            return response()->view('admin.problem',compact('heading','detail','destination','link'),$status,$error->getHeaders())
                ->header('Cache-Control','private, no-store');
        });
    })->create();
