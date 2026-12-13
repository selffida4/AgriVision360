<?php

use App\Http\Controllers\Admin\OverviewController;
use App\Http\Controllers\RecoveryController;
use App\Http\Middleware\AdminLocale;
use Illuminate\Support\Facades\Route;

Route::prefix('admin')->name('admin.')->middleware(AdminLocale::class)->group(function () {
    Route::view('login', 'admin.credentials', ['changing'=>false])->name('login');
    Route::post('login', [RecoveryController::class, 'adminLogin'])->middleware('throttle:sign-in')->name('sign-in');
    Route::middleware(['admin.account','auth.session'])->group(function () {
        Route::get('/', OverviewController::class)->name('overview');
        Route::view('password', 'admin.credentials', ['changing'=>true])->name('password');
        Route::post('password', [RecoveryController::class,'changeAdminPassword'])->middleware('throttle:recovery')->name('password.update');
        Route::post('logout', [RecoveryController::class,'adminLogout'])->name('logout');
        require __DIR__.'/admin-management.php';
    });
});
