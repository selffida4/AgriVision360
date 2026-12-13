<?php

namespace App\Services;

use App\Models\User;
use App\Support\Identity;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Symfony\Component\Mailer\Exception\TransportExceptionInterface;

class AuthService
{
    public function saveAccount(array $values, ?User $user = null): User
    {
        try {
            return DB::transaction(function () use ($values, $user): User {
                $fields = Arr::only($values, [
                    'name', 'phone', 'email', 'district_or_service_area',
                    'preferred_language', 'contact_visibility',
                ]);
                if ($user === null) {
                    $fields['role'] = $values['role'];
                    $fields['password'] = Hash::make($values['password']);
                    $account = User::create($fields);
                } else {
                    $account = User::query()->lockForUpdate()->findOrFail($user->id);
                    if ($account->email !== ($fields['email'] ?? null)) {
                        $this->deleteReset($account);
                    }
                    $account->update($fields + ['email' => null]);
                }

                if ($account->role === User::PROVIDER) {
                    $account->serviceCategories()->sync($values['service_categories']);
                }

                return $account->refresh()->load('serviceCategories');
            });
        } catch (UniqueConstraintViolationException $exception) {
            foreach (['phone', 'email'] as $field) {
                if (isset($values[$field]) && User::query()->where($field, $values[$field])
                    ->when($user, fn ($query) => $query->whereKeyNot($user->id))->exists()) {
                    throw ValidationException::withMessages([$field => 'This value is already in use.']);
                }
            }
            throw $exception;
        }
    }

    public function authenticate(string $identifier, string $password, bool $mobile): ?User
    {
        $normalized = Identity::identifier($identifier);
        $field = str_contains($normalized, '@') ? 'email' : 'phone';
        $user = User::where($field, $normalized)->first();
        if ($user === null) {
            Hash::make(Str::random(32));
            return null;
        }

        if (! Hash::check($password, $user->password) || ! $user->isActive()) {
            return null;
        }

        return ($mobile ? $user->isMobileUser() : $user->role === User::ADMIN) ? $user : null;
    }

    public function issueMobileToken(string $identifier, string $password): ?array
    {
        return DB::transaction(function () use ($identifier, $password): ?array {
            $user = $this->authenticate($identifier, $password, true);
            if ($user === null) {
                return null;
            }

            $locked = User::query()->lockForUpdate()->findOrFail($user->id);
            if (! $locked->isActive() || $locked->password !== $user->password) {
                return null;
            }

            $token = $locked->createToken('android', ['*'], now()->addMinutes(config('sanctum.expiration')));
            return [$locked->load('serviceCategories'), $token->plainTextToken];
        });
    }

    public function requestReset(string $email): void
    {
        $email = strtolower(trim($email));
        $token = Str::random(64);
        $found = DB::transaction(function () use ($email, $token): bool {
            $user = User::where('email', $email)->lockForUpdate()->first();
            if ($user === null || ! $user->isMobileUser() || ! $user->isActive()) {
                return false;
            }
            DB::table('password_reset_tokens')->updateOrInsert(
                ['user_id' => $user->id],
                ['token_hash' => hash('sha256', $token), 'created_at' => now()],
            );
            return true;
        });

        if (! $found) {
            return;
        }

        if (config('mail.default') === 'log') {
            Log::warning('Password reset mail requires a non-logging transport.');
            return;
        }

        try {
            $url = rtrim(config('app.url'), '/').route('password.reset.form', absolute: false).'#'.$token;
            Mail::raw("Use this link within 60 minutes to change your AgriVision360 password:\n".$url,
                fn ($message) => $message->to($email)->subject('AgriVision360 password reset'));
        } catch (TransportExceptionInterface) {
            Log::warning('Password reset mail delivery failed.');
        }
    }

    public function resetPassword(string $token, string $password): bool
    {
        $hash = hash('sha256', $token);
        $accountId = DB::table('password_reset_tokens')->where('token_hash', $hash)->value('user_id');
        if ($accountId === null) {
            return false;
        }

        return DB::transaction(function () use ($hash, $accountId, $password): bool {
            $user = User::query()->lockForUpdate()->find($accountId);
            $valid = DB::table('password_reset_tokens')->where('user_id', $accountId)
                ->where('token_hash', $hash)->where('created_at', '>', now()->subHour())->exists();
            if (! $valid || $user === null || ! $user->isActive() || ! $user->isMobileUser()) {
                return false;
            }
            $this->setPassword($user, $password);
            return true;
        });
    }

    public function changePassword(User $user, string $current, string $replacement): void
    {
        DB::transaction(function () use ($user, $current, $replacement): void {
            $account = User::query()->lockForUpdate()->findOrFail($user->id);
            if (! $account->isActive() || ! Hash::check($current, $account->password)) {
                throw ValidationException::withMessages(['current_password' => 'The current password is incorrect.']);
            }
            if (Hash::check($replacement, $account->password)) {
                throw ValidationException::withMessages(['password' => 'Choose a different password.']);
            }
            $this->setPassword($account, $replacement);
            if ($account->role === User::ADMIN) {
                $this->audit($account, $account, 'admin_password_changed', 'Own password changed.');
            }
        });
    }

    public function assistedReset(User $admin, string $verifiedPhone): ?string
    {
        abort_unless($admin->role === User::ADMIN && $admin->isActive() && ! $admin->must_change_password, 403);

        return DB::transaction(function () use ($admin, $verifiedPhone): ?string {
            $target = User::where('phone', Identity::phone($verifiedPhone))->lockForUpdate()->first();
            if ($target === null || ! $target->isActive() || ! $target->isMobileUser() || $target->email !== null) {
                return null;
            }

            $temporary = Str::random(20);
            $this->setPassword($target, $temporary, true);
            $this->audit($admin, $target, 'assisted_password_reset', 'Registered phone verified by direct contact.');
            return $temporary;
        });
    }

    public function audit(User $actor, User $target, string $action, string $reason): void
    {
        DB::table('admin_activity_logs')->insert([
            'actor_id' => $actor->id, 'target_id' => $target->id,
            'action' => $action, 'reason' => $reason, 'created_at' => now(),
        ]);
    }

    private function setPassword(User $user, string $password, bool $mustChange = false): void
    {
        $user->update(['password' => Hash::make($password), 'must_change_password' => $mustChange]);
        $user->tokens()->delete();
        $this->deleteReset($user);
    }

    private function deleteReset(User $user): void
    {
        DB::table('password_reset_tokens')->where('user_id', $user->id)->delete();
    }
}
