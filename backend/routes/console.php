<?php

Schedule::call(fn () => app(MarketOffers::class)->expire())->name('marketplace-expiry')->everyMinute()->withoutOverlapping();

use App\Http\Requests\AccountRequest;
use App\Models\User;
use App\Services\AuthService;
use App\Services\MarketOffers;
use App\Support\Identity;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schedule;
use Illuminate\Support\Facades\Validator;

Artisan::command('agrivision:create-admin', function (): int {
    $input = [
        'name' => $this->ask('Administrator full name'),
        'phone' => Identity::phone((string) $this->ask('Registered phone number')),
        'email' => strtolower(trim((string) $this->ask('Email, if available'))) ?: null,
        'password' => $this->secret('Initial password'),
        'password_confirmation' => $this->secret('Confirm initial password'),
    ];
    $validator = Validator::make($input, [
        'name' => 'required|string|max:120',
        'phone' => ['required', 'regex:/^\+[1-9][0-9]{7,14}$/D', 'unique:users,phone'],
        'email' => 'nullable|email|max:254|unique:users,email',
        'password' => AccountRequest::passwordRules(),
    ]);

    if ($validator->fails()) {
        foreach ($validator->errors()->all() as $message) {
            $this->error($message);
        }

        return 1;
    }

    return Cache::lock('first-admin-provisioning', 30)->block(5, function () use ($input): int {
        if (User::where('role', User::ADMIN)->exists()) {
            $this->error('An administrator already exists.');

            return 1;
        }
        DB::transaction(function () use ($input): void {
            $admin = User::create([
                'name' => $input['name'], 'phone' => $input['phone'], 'email' => $input['email'],
                'password' => Hash::make($input['password']), 'role' => User::ADMIN,
                'must_change_password' => true,
            ]);
            app(AuthService::class)->audit($admin, $admin, 'first_admin_provisioned', 'Provisioned from the protected deployment command.');
        });
        $this->info('First administrator created. Change the initial password at first sign-in.');

        return 0;
    });
})->purpose('Provision the first administrator with interactive credentials');
