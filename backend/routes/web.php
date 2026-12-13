<?php

use App\Http\Controllers\RecoveryController;
use Illuminate\Support\Facades\Route;

Route::get('/password/reset', [RecoveryController::class, 'resetForm'])->name('password.reset.form');
Route::post('/password/reset', [RecoveryController::class, 'reset'])
    ->middleware('throttle:recovery')->name('password.reset');

require __DIR__.'/admin.php';
