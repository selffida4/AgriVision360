<?php

namespace Tests\Feature;

use App\Models\User;

use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class StageOneAuthTest extends TestCase
{
    use RefreshDatabase;

    private const PASSWORD = 'stage-one-test-password';
    private const FARMER = '+923001000001';

    public function test_public_roles_and_category_validation(): void
    {
        $payload = $this->registration();
        $this->postJson('/api/v1/auth/register', [...$payload, 'role' => 'admin'])
            ->assertUnprocessable()->assertJsonValidationErrors('role');
        $this->postJson('/api/v1/auth/register', [...$payload, 'role' => 'service_provider'])
            ->assertUnprocessable()->assertJsonValidationErrors('service_categories');

        $this->seed(DatabaseSeeder::class);
        $this->getJson('/api/v1/service-categories')->assertOk()->assertJsonFragment(['machinery_rental']);
        $this->postJson('/api/v1/auth/register', $payload)->assertCreated()
            ->assertJsonPath('data.role', 'farmer')->assertJsonMissingPath('data.token');
        $this->postJson('/api/v1/auth/register', [
            ...$payload, 'phone' => '03001000002', 'role' => 'service_provider',
            'service_categories' => ['machinery_rental'],
        ])->assertCreated()->assertJsonPath('data.service_categories.0', 'machinery_rental');
        $this->assertDatabaseHas('users', ['phone' => self::FARMER, 'contact_visibility' => 'hidden']);
        $this->assertTrue(Hash::check(self::PASSWORD, User::where('phone', self::FARMER)->firstOrFail()->password));
    }

    public function test_login_with_phone_and_email_session_restore_and_logout(): void
    {
        $this->postJson('/api/v1/auth/register', $this->registration('farmer@example.test'))->assertCreated();
        $this->postJson('/api/v1/auth/login', ['identifier' => 'farmer@example.test', 'password' => 'wrong-password'])
            ->assertUnauthorized()->assertJsonPath('code', 'invalid_credentials');
        $phoneToken = $this->signIn('03001000001');
        $emailToken = $this->signIn('FARMER@example.test');

        $this->tokenRequest('GET', '/api/v1/me', $phoneToken)->assertOk()
            ->assertJsonPath('data.role', 'farmer')->assertJsonMissingPath('data.password');
        $this->tokenRequest('POST', '/api/v1/auth/logout', $phoneToken)->assertOk();
        $this->tokenRequest('GET', '/api/v1/me', $phoneToken)->assertUnauthorized();
        $this->tokenRequest('GET', '/api/v1/me', $emailToken)->assertOk();
    }

    public function test_profile_updates_cannot_change_roles_and_password_change_revokes_all_tokens(): void
    {
        $this->postJson('/api/v1/auth/register', $this->registration())->assertCreated();
        $one = $this->signIn(self::FARMER);
        $two = $this->signIn(self::FARMER);
        $profile = [
            'name' => 'Test Farmer', 'phone' => self::FARMER, 'district_or_service_area' => 'Vehari',
            'preferred_language' => 'ur', 'contact_visibility' => 'deal_contacts',
        ];
        $this->tokenRequest('PUT', '/api/v1/profile', $one, [...$profile, 'role' => 'admin'])
            ->assertUnprocessable()->assertJsonValidationErrors('role');
        $this->tokenRequest('PUT', '/api/v1/profile', $one, $profile)->assertOk()
            ->assertJsonPath('data.contact_visibility', 'deal_contacts')
            ->assertJsonPath('data.preferred_language', 'ur');
        $this->tokenRequest('POST', '/api/v1/auth/password/change', $one, [
            'current_password' => self::PASSWORD, 'password' => 'replacement-password',
            'password_confirmation' => 'replacement-password',
        ])->assertOk();
        $this->tokenRequest('GET', '/api/v1/me', $one)->assertUnauthorized();
        $this->tokenRequest('GET', '/api/v1/me', $two)->assertUnauthorized();
        $this->signIn(self::FARMER, 'replacement-password');
    }

    public function test_email_reset_is_single_use_and_revokes_tokens(): void
    {
        $this->postJson('/api/v1/auth/register', $this->registration('farmer@example.test'))->assertCreated();
        $oldToken = $this->signIn(self::FARMER);
        $this->postJson('/api/v1/auth/password/recovery', ['email' => 'farmer@example.test'])->assertOk();
        $email = Mail::getSymfonyTransport()->messages()->sole()->getOriginalMessage();
        $this->assertSame(1, preg_match('~/password/reset#([A-Za-z0-9]{64})(?:\s|$)~', $email->getTextBody(), $match));
        $plain = $match[1];
        $this->assertDatabaseCount('password_reset_tokens', 1);
        $this->assertDatabaseHas('password_reset_tokens', ['token_hash' => hash('sha256', $plain)]);
        $payload = ['token' => $plain, 'password' => 'recover-new-password', 'password_confirmation' => 'recover-new-password'];

        $this->post('/password/reset', $payload)->assertOk()->assertSee('Your password has been changed.');
        $this->postJson('/api/v1/auth/password/reset', $payload)->assertUnprocessable();
        $this->tokenRequest('GET', '/api/v1/me', $oldToken)->assertUnauthorized();
        $this->signIn(self::FARMER, 'recover-new-password');
    }

    public function test_assisted_reset_requires_admin_and_forces_first_sign_in_change(): void
    {
        $this->postJson('/api/v1/auth/register', $this->registration())->assertCreated();
        $old = $this->signIn(self::FARMER);
        $admin = User::create([
            'name' => 'Administrator Test', 'phone' => '+923001000003',
            'role' => 'admin', 'password' => Hash::make(self::PASSWORD),
        ]);

        $target = User::where('phone', self::FARMER)->firstOrFail();
        $path = "/admin/users/$target->id/recover";
        $this->post($path)->assertRedirect('/admin/login');
        $this->postJson('/api/v1/auth/login', ['identifier' => $admin->phone, 'password' => self::PASSWORD])
            ->assertUnauthorized();
        $temporary = $this->actingAs($admin->refresh(), 'web')->post($path, [
            'reason'=>'Verified by direct contact','verified'=>1,'confirm'=>1,'revision'=>0,
        ])->assertOk()->viewData('temporary');
        $this->assertNotNull($temporary);
        $this->assertDatabaseHas('portal_events', ['actor_id' => $admin->id, 'target_id'=>$target->id, 'action'=>'recover']);
        $this->tokenRequest('GET', '/api/v1/me', $old)->assertUnauthorized();
        $token = $this->signIn(self::FARMER, $temporary);
        $this->tokenRequest('GET', '/api/v1/me', $token)->assertOk()->assertJsonPath('data.must_change_password', true);
        $this->tokenRequest('PUT', '/api/v1/profile', $token)->assertForbidden()
            ->assertJsonPath('code', 'password_change_required');
        $this->tokenRequest('POST', '/api/v1/auth/password/change', $token, [
            'current_password' => $temporary, 'password' => 'no-longer-temporary',
            'password_confirmation' => 'no-longer-temporary',
        ])->assertOk();
        $next = $this->signIn(self::FARMER, 'no-longer-temporary');
        $this->tokenRequest('GET', '/api/v1/me', $next)->assertOk()->assertJsonPath('data.must_change_password', false);
    }

    public function test_suspended_and_expired_tokens_cannot_restore_a_session(): void
    {
        $this->postJson('/api/v1/auth/register', $this->registration())->assertCreated();
        $token = $this->signIn(self::FARMER);
        $user = User::where('phone', self::FARMER)->firstOrFail();
        $user->tokens()->update(['expires_at' => now()->subSecond()]);
        $this->tokenRequest('GET', '/api/v1/me', $token)->assertUnauthorized();
        $token = $this->signIn(self::FARMER);
        $user->update(['account_status' => 'suspended']);
        $this->tokenRequest('GET', '/api/v1/me', $token)->assertUnauthorized();
    }

    private function signIn(string $identifier, string $password = self::PASSWORD): string
    {
        return $this->postJson('/api/v1/auth/login', compact('identifier', 'password'))
            ->assertOk()->json('data.token');
    }

    private function tokenRequest(string $method, string $path, string $token, array $payload = [])
    {
        $this->app['auth']->forgetGuards();
        return $this->json($method, $path, $payload, ['Authorization' => 'Bearer '.$token]);
    }

    private function registration(?string $email = null): array
    {
        return [
            'name' => 'Test Farmer', 'phone' => '03001000001', 'email' => $email,
            'district_or_service_area' => 'Vehari', 'preferred_language' => 'en', 'role' => 'farmer',
            'password' => self::PASSWORD, 'password_confirmation' => self::PASSWORD,
        ];
    }
}
