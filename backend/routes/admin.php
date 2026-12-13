<?php

use App\Http\Controllers\Admin\OverviewController;
use App\Http\Controllers\RecoveryController;
use App\Http\Middleware\AdminLocale;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::prefix('admin')->name('admin.')->middleware(AdminLocale::class)->group(function () {
    Route::view('login', 'admin.credentials', ['changing'=>false])->name('login');
    Route::post('login', [RecoveryController::class, 'adminLogin'])->middleware('throttle:sign-in')->name('sign-in');
    Route::post('locale', function (Request $request) {
        $request->session()->put('admin_locale', $request->validate(['locale'=>'required|in:en,ur'])['locale']);
        $path = parse_url(url()->previous(), PHP_URL_PATH);
        if (!is_string($path) || !preg_match('~^/admin(?:/[a-zA-Z0-9/-]+)?$~D', $path)) {
            return redirect('/admin/login');
        }
        parse_str(parse_url(url()->previous(), PHP_URL_QUERY) ?? '', $query);
        $filters = array_intersect_key($query, array_flip(['q','role','status','page','state','target_type','target_id','actor_id','action','from','to','outcome','language','family']));
        return redirect($path.($filters ? '?'.http_build_query($filters) : ''));
    })->name('locale');
    Route::middleware(['admin.account','auth.session'])->group(function () {
        Route::get('/', OverviewController::class)->name('overview');
        Route::view('password', 'admin.credentials', ['changing'=>true])->name('password');
        Route::post('password', [RecoveryController::class,'changeAdminPassword'])->middleware('throttle:recovery')->name('password.update');
        Route::post('logout', [RecoveryController::class,'adminLogout'])->name('logout');
        require __DIR__.'/admin-management.php';
    });
});
