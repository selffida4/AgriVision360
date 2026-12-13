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
        $initial = ! User::where('role', User::ADMIN)->exists();
        DB::transaction(function () use ($input, $initial): void {
            $admin = User::create([
                'name' => $input['name'], 'phone' => $input['phone'], 'email' => $input['email'],
                'password' => Hash::make($input['password']), 'role' => User::ADMIN,
                'must_change_password' => true,
            ]);
            app(AuthService::class)->audit($admin, $admin, $initial ? 'first_admin_provisioned' : 'admin_provisioned', 'Provisioned from the protected deployment command.');
        });
        $this->info('Administrator created. Initial password rotation is required.');

        return 0;
    });
})->purpose('Provision an administrator with interactive credentials');

Artisan::command('agrivision:recover-admin', function (): int {
    $phone = Identity::phone((string) $this->ask('Registered administrator phone'));
    $values = ['password'=>$this->secret('Temporary password'), 'password_confirmation'=>$this->secret('Confirm temporary password'),
        'reason'=>trim((string) $this->ask('Deployment recovery reason'))];
    $check = Validator::make($values, ['password'=>AccountRequest::passwordRules(), 'reason'=>'required|string|max:255']);
    if ($check->fails()) { $this->error('Invalid password, confirmation or reason.'); return 1; }
    return DB::transaction(function () use ($phone,$values) {
        $account = User::where('role',User::ADMIN)->where('account_status','active')->where('phone',$phone)->lockForUpdate()->first();
        if (!$account) { $this->error('Eligible administrator not found.'); return 1; }
        $account->update(['password'=>Hash::make($values['password']), 'must_change_password'=>true]);
        $account->tokens()->delete();
        app(AuthService::class)->audit($account,$account,'deployment_admin_recovery',$values['reason']);
        $this->info('Credential replaced by deployment operator. Rotation required.');
        return 0;
    });
})->purpose('Recover an administrator through the controlled deployment console');
