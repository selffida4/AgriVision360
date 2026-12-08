<?php

use App\Http\Controllers\Api\ActivityController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CycleController;
use App\Http\Controllers\Api\FarmController;
use App\Http\Controllers\Api\HarvestController;
use App\Models\Farm;
use Illuminate\Support\Facades\Route;

Route::get('/service-categories', [AuthController::class, 'categories'])->middleware('throttle:60,1');
Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:registration')->name('mobile.register');
Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:sign-in');
Route::post('/auth/password/recovery', [AuthController::class, 'requestReset'])->middleware('throttle:recovery');
Route::post('/auth/password/reset', [AuthController::class, 'reset'])->middleware('throttle:recovery');

Route::middleware(['auth:sanctum', 'mobile.account'])->name('mobile.')->group(function (): void {
    Route::get('/me', [AuthController::class, 'me'])->name('me');
    Route::put('/profile', [AuthController::class, 'profile'])->name('profile');
    Route::post('/auth/logout', [AuthController::class, 'logout'])->name('logout');
    Route::post('/auth/password/change', [AuthController::class, 'changePassword'])
        ->middleware('throttle:recovery')->name('password.change');

    Route::middleware('can:viewAny,'.Farm::class)->controller(FarmController::class)->group(function (): void {
        Route::get('/marketplace/harvest-batches', \App\Http\Controllers\Api\MarketplaceHarvestController::class);
        Route::controller(ActivityController::class)->group(function (): void {
            Route::get('/activities', 'index')->name('activities.index');
            Route::get('/activities/reminders', 'reminders')->name('activities.reminders');
            Route::get('/activities/{activity}', 'show')->whereNumber('activity')->name('activities.show');
            Route::put('/activities/{activity}', 'change')->whereNumber('activity')->name('activities.update');
            foreach (['postpone', 'complete', 'cancel'] as $action) {
                Route::post('/activities/{activity}/'.$action, 'change')->whereNumber('activity')->name('activities.'.$action);
            }
        });
        Route::get('/farms', 'index')->name('farms.index');
        Route::post('/farms', 'store')->name('farms.store');
        Route::prefix('farms/{farm}')->whereNumber('farm')->middleware('can:manage,farm')->group(function (): void {
            Route::get('/', 'show')->name('farms.show');
            Route::put('/', 'update')->name('farms.update');
            Route::post('/archive', 'archive')->name('farms.archive');
            Route::delete('/', 'destroy')->name('farms.destroy');
            Route::post('/fields', 'storeField')->name('fields.store');
            Route::get('/fields/{field}', 'showField')->whereNumber('field')->name('fields.show');
            Route::put('/fields/{field}', 'updateField')->whereNumber('field')->name('fields.update');
            Route::post('/fields/{field}/archive', 'archive')->whereNumber('field')->name('fields.archive');
            Route::delete('/fields/{field}', 'destroy')->whereNumber('field')->name('fields.destroy');
            Route::prefix('fields/{field}/cycles')->whereNumber('field')->controller(CycleController::class)->group(function (): void {
                Route::get('/', 'index')->name('cycles.index');
                Route::post('/', 'save')->name('cycles.store');
                Route::put('/{cycle}', 'save')->whereNumber('cycle')->name('cycles.update');
                Route::post('/{cycle}/archive', 'archive')->whereNumber('cycle')->name('cycles.archive');
                Route::post('/{cycle}/activities', [ActivityController::class, 'store'])->whereNumber('cycle')->name('activities.store');
                Route::get('/{cycle}', 'show')->whereNumber('cycle')->name('cycles.show');
                Route::prefix('{cycle}/expenses')->whereNumber('cycle')->controller(\App\Http\Controllers\Api\ExpenseController::class)->group(function (): void {
                    Route::get('/', 'read');
                    Route::get('/options', 'options');
                    Route::get('/{expense}/crop-shares', [\App\Http\Controllers\Api\CropShareController::class, 'show'])->whereNumber('expense');
                    Route::put('/{expense}/crop-shares', [\App\Http\Controllers\Api\CropShareController::class, 'save'])->whereNumber('expense');
                    Route::get('/{expense}', 'read')->whereNumber('expense');
                    Route::post('/', 'save');
                    Route::put('/{expense}', 'save')->whereNumber('expense');
                    Route::post('/{expense}/confirm-actual', 'save')->whereNumber('expense')->name('expenses.confirm');
                });
                Route::prefix('{cycle}/harvests')->whereNumber('cycle')->controller(HarvestController::class)->group(function (): void {
                    Route::get('/', 'read');
                    Route::get('/{harvest}', 'read')->whereNumber('harvest');
                    Route::post('/', 'save');
                    Route::put('/{harvest}', 'save')->whereNumber('harvest');
                    Route::prefix('{harvest}/losses')->whereNumber('harvest')->controller(\App\Http\Controllers\Api\LossController::class)->group(function (): void {
                        Route::get('/', 'index');
                        Route::post('/', 'save');
                        Route::put('/{loss}', 'save')->whereNumber('loss');
                        Route::post('/{loss}/reverse', 'save')->whereNumber('loss')->name('losses.reverse');
                    });
                });
                Route::post('/{cycle}/start', 'progress')->whereNumber('cycle')->name('cycles.start');
                Route::post('/{cycle}/harvest-complete', 'progress')->whereNumber('cycle')->name('cycles.harvest');
            });
        });
    });
});
