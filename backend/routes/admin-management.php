<?php

use App\Http\Controllers\Admin\UsersController;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Admin\ModerationController;
use App\Http\Controllers\Admin\CategoriesController;
use App\Http\Controllers\Admin\KnowledgeController;
use App\Http\Controllers\Admin\ActivityController;

Route::get('settings/activity',[ActivityController::class,'index'])->name('settings.activity');
Route::get('settings/activity/{origin}/{id}',[ActivityController::class,'show'])->whereNumber('id')->name('settings.event');

Route::get('knowledge',[KnowledgeController::class,'index'])->name('knowledge');
Route::get('knowledge/create',[KnowledgeController::class,'edit'])->name('knowledge.create');
Route::get('knowledge/{id}/edit',[KnowledgeController::class,'edit'])->whereNumber('id')->name('knowledge.edit');
Route::get('knowledge/{id}/preview',[KnowledgeController::class,'preview'])->whereNumber('id')->name('knowledge.preview');
Route::post('knowledge/{id?}',[KnowledgeController::class,'save'])->whereNumber('id')->name('knowledge.save');
Route::post('knowledge/{id}/{action}',[KnowledgeController::class,'transition'])->whereNumber('id')
    ->whereIn('action',['review','review_publish','publish','unpublish','retire'])->name('knowledge.transition');

Route::get('settings',[CategoriesController::class,'index'])->name('settings');
Route::post('settings/categories/{id?}',[CategoriesController::class,'save'])->whereNumber('id')->name('settings.save');
Route::post('settings/categories/{id}/{action}',[CategoriesController::class,'transition'])->whereNumber('id')->whereIn('action',['activate','deactivate'])->name('settings.transition');

Route::get('moderated-listings/{id}',[ModerationController::class,'listing'])->whereNumber('id')->name('reports.listing');
Route::get('reports',[ModerationController::class,'index'])->name('reports');
Route::get('reports/{id}',[ModerationController::class,'show'])->whereNumber('id')->name('reports.show');
Route::get('reports/{id}/evidence/{image}',[ModerationController::class,'evidence'])->whereNumber(['id','image'])->name('reports.evidence');
Route::post('reports/{id}/decision',[ModerationController::class,'decide'])->whereNumber('id')->name('reports.decide');
Route::post('moderated-listings/{id}/restore',[ModerationController::class,'restore'])->whereNumber('id')->name('reports.restore');

Route::get('users',[UsersController::class,'index'])->name('users');
Route::get('users/{id}',[UsersController::class,'show'])->whereNumber('id')->name('users.show');
Route::post('users/{id}/{action}',[UsersController::class,'change'])->whereNumber('id')
    ->whereIn('action',['suspend','reinstate','recover'])->middleware('throttle:admin-actions')->name('users.change');
