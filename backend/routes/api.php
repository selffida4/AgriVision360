<?php

use App\Http\Controllers\Api\ActivityController;
use App\Http\Controllers\Api\KnowledgeController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CropAdviceController;
use App\Http\Controllers\Api\CropDecisionController;
use App\Http\Controllers\Api\CropListingController;
use App\Http\Controllers\Api\CropReportController;
use App\Http\Controllers\Api\CropShareController;
use App\Http\Controllers\Api\CycleController;
use App\Http\Controllers\Api\DashboardSectionController;
use App\Http\Controllers\Api\ExpenseController;
use App\Http\Controllers\Api\FarmController;
use App\Http\Controllers\Api\HarvestController;
use App\Http\Controllers\Api\ListingImageController;
use App\Http\Controllers\Api\LossController;
use App\Http\Controllers\Api\MarketEnquiryController;
use App\Http\Controllers\Api\MarketNotificationController;
use App\Http\Controllers\Api\MarketOfferController;
use App\Http\Controllers\Api\MarketplaceHarvestController;
use App\Http\Controllers\Api\MarketplaceListingController;
use App\Http\Controllers\Api\MarketReportController;
use App\Http\Controllers\Api\OfferComparisonController;
use App\Http\Controllers\Api\SaleController;
use App\Models\Farm;
use Illuminate\Support\Facades\Route;

Route::get('/service-categories', [AuthController::class, 'categories'])->middleware('throttle:60,1');
Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:registration')->name('mobile.register');
Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:sign-in');
Route::post('/auth/password/recovery', [AuthController::class, 'requestReset'])->middleware('throttle:recovery');
Route::post('/auth/password/reset', [AuthController::class, 'reset'])->middleware('throttle:recovery');

Route::middleware(['auth:sanctum', 'mobile.account'])->name('mobile.')->group(function (): void {
    Route::post('/reports/crops/{id}/{action}', [CropDecisionController::class, 'transition'])->whereNumber('id')->whereIn('action', ['close', 'reopen']);
    Route::post('/reports/estimates/{id}/not-incurred', [CropDecisionController::class, 'notIncurred'])->whereNumber('id');
    Route::get('/knowledge/articles', [KnowledgeController::class, 'index']);
    Route::get('/knowledge/articles/{id}', [KnowledgeController::class, 'show'])->whereNumber('id');
    Route::get('/recommendations', CropAdviceController::class);
    Route::post('/recommendations/dismiss', CropAdviceController::class);
    Route::get('/reports/season', [CropReportController::class, 'season']);
    Route::get('/reports/crops', [CropReportController::class, 'index']);
    Route::get('/reports/crops/{id}', [CropReportController::class, 'show'])->whereNumber('id');
    Route::get('/reports/crops/{id}/closure', [CropReportController::class, 'readiness'])->whereNumber('id');
    Route::get('/dashboard/{section}', DashboardSectionController::class);
    Route::controller(SaleController::class)->group(function () {
        Route::get('/sale-cycles', 'cycles');
        Route::get('/sale-cycles/{cycle}/options', 'options')->whereNumber('cycle');
        Route::post('/sale-cycles/{cycle}/preview', 'preview')->whereNumber('cycle');
        Route::get('/sale-cycles/{cycle}/sales', 'index')->whereNumber('cycle');
        Route::post('/sale-cycles/{cycle}/sales', 'store')->whereNumber('cycle');
        Route::get('/sales/{id}', 'detail')->whereNumber('id');
        Route::put('/sales/{id}', 'correct')->whereNumber('id');
        Route::post('/sales/{id}/confirm-costs', 'confirm')->whereNumber('id');
        Route::match(['get', 'put'], '/sale-cycles/{cycle}/expenses/{expense}/sale-allocations', 'costs')->whereNumber(['cycle', 'expense']);
    });
    Route::get('/marketplace/listings/{id}/comparison', OfferComparisonController::class)->whereNumber('id');
    Route::get('/marketplace/options', [MarketplaceListingController::class, 'options']);
    Route::get('/marketplace/offers', [MarketOfferController::class, 'index']);
    Route::get('/marketplace/offers/{id}', [MarketOfferController::class, 'index'])->whereNumber('id');
    Route::post('/marketplace/listings/{id}/offers', [MarketOfferController::class, 'store'])->whereNumber('id');
    Route::post('/marketplace/offers/{id}/{action}', [MarketOfferController::class, 'change'])->whereNumber('id')->whereIn('action', ['accept', 'decline', 'withdraw', 'cancel']);
    Route::get('/marketplace/notifications', [MarketNotificationController::class, 'index']);
    Route::put('/marketplace/notifications/{id}/read', [MarketNotificationController::class, 'read'])->whereNumber('id');
    Route::get('/marketplace/enquiries', [MarketEnquiryController::class, 'index']);
    Route::post('/marketplace/enquiries/{id}/close', [MarketEnquiryController::class, 'close'])->whereNumber('id');
    Route::get('/marketplace/enquiries/{id}', [MarketEnquiryController::class, 'index'])->whereNumber('id');
    Route::post('/marketplace/listings/{id}/enquiries', [MarketEnquiryController::class, 'store'])->whereNumber('id');
    Route::post('/marketplace/enquiries/{id}/respond', [MarketEnquiryController::class, 'respond'])->whereNumber('id');
    Route::get('/marketplace/listings', [MarketplaceListingController::class, 'index']);
    Route::get('/marketplace/listings/{id}', [MarketplaceListingController::class, 'show'])->whereNumber('id');
    Route::post('/marketplace/listings/{id}/{action}', [MarketplaceListingController::class, 'transition'])->whereNumber('id')->whereIn('action', ['pause', 'resume', 'close']);
    Route::get('/marketplace/listings/{id}/images/{image}', [ListingImageController::class, 'show'])->whereNumber(['id', 'image']);
    Route::post('/marketplace/listings/{id}/images', [ListingImageController::class, 'store'])->whereNumber('id');
    Route::delete('/marketplace/listings/{id}/images/{image}', [ListingImageController::class, 'destroy'])->whereNumber(['id', 'image']);
    Route::put('/marketplace/listings/{id}/favourite', [MarketplaceListingController::class, 'favourite'])->whereNumber('id');
    Route::post('/marketplace/provider-listings', [MarketplaceListingController::class, 'save']);
    Route::post('/marketplace/crop-listings', [CropListingController::class, 'save']);
    Route::put('/marketplace/crop-listings/{id}', [CropListingController::class, 'save'])->whereNumber('id');
    Route::put('/marketplace/provider-listings/{id}', [MarketplaceListingController::class, 'save'])->whereNumber('id');
    Route::post('/marketplace/reports', MarketReportController::class);
    Route::get('/marketplace/report-targets/{type}/{id}', [MarketReportController::class, 'target'])->whereNumber('id');
    Route::get('/me', [AuthController::class, 'me'])->name('me');
    Route::put('/profile', [AuthController::class, 'profile'])->name('profile');
    Route::post('/auth/logout', [AuthController::class, 'logout'])->name('logout');
    Route::post('/auth/password/change', [AuthController::class, 'changePassword'])
        ->middleware('throttle:recovery')->name('password.change');

    Route::middleware('can:viewAny,'.Farm::class)->controller(FarmController::class)->group(function (): void {
        Route::get('/marketplace/harvest-batches', MarketplaceHarvestController::class);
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
                Route::prefix('{cycle}/expenses')->whereNumber('cycle')->controller(ExpenseController::class)->group(function (): void {
                    Route::get('/', 'read');
                    Route::get('/options', 'options');
                    Route::get('/{expense}/crop-shares', [CropShareController::class, 'show'])->whereNumber('expense');
                    Route::put('/{expense}/crop-shares', [CropShareController::class, 'save'])->whereNumber('expense');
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
                    Route::prefix('{harvest}/losses')->whereNumber('harvest')->controller(LossController::class)->group(function (): void {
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
