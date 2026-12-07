<?php

use App\Http\Controllers\RecoveryController;
use Illuminate\Support\Facades\Route;

Route::get('/password/reset', [RecoveryController::class, 'resetForm'])->name('password.reset.form');
Route::post('/password/reset', [RecoveryController::class, 'reset'])
    ->middleware('throttle:recovery')->name('password.reset');

Route::prefix('admin')->name('admin.')->group(function (): void {
    Route::view('/login', 'admin.login')->name('login');
    Route::post('/login', [RecoveryController::class, 'adminLogin'])->middleware('throttle:sign-in')->name('sign-in');
    Route::middleware('admin.account')->group(function (): void {
        Route::view('/recovery', 'admin.recovery')->name('recovery');
        Route::post('/recovery', [RecoveryController::class, 'assistedReset'])
            ->middleware('throttle:recovery')->name('recovery.create');
        Route::view('/password', 'admin.password')->name('password');
        Route::post('/password', [RecoveryController::class, 'changeAdminPassword'])
            ->middleware('throttle:recovery')->name('password.update');
        Route::post('/logout', [RecoveryController::class, 'adminLogout'])->name('logout');
    });
});
