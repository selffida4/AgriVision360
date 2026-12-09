<?php

namespace Tests\Feature;

use App\Models\Listing;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class MarketplaceTest extends TestCase
{
    use RefreshDatabase;

    private const LISTINGS = '/api/v1/marketplace/provider-listings';

    private const REPORTS = '/api/v1/marketplace/reports';

    private const DRAFT = ['category' => 'machinery_sales', 'billing_unit' => 'per_item', 'title' => 'Thresher',
        'location' => 'Hafizabad', 'availability' => 'Weekdays', 'price_pkr' => '12345678912345678.45'];

    private function actor(string $role): User
    {
        $user = User::create(['name' => 'Test', 'phone' => fake()->unique()->numerify('030########'), 'role' => $role,
            'password' => 'fixture', 'account_status' => 'active']);
        Sanctum::actingAs($user);

        return $user;
    }

    public function test_billing_matrix_updates_precision_and_ownership(): void
    {
        $provider = $this->actor(User::PROVIDER);
        $id = $this->postJson(self::LISTINGS, self::DRAFT)->assertCreated()->assertJsonPath('data.price_pkr', self::DRAFT['price_pkr'])->json('data.id');
        $options = $this->getJson('/api/v1/marketplace/options')->assertOk()->json('data.billing_units');
        $expected = ['machinery_sales' => ['per_item'], 'machinery_rental' => ['per_hour', 'per_day', 'per_acre'],
            'labour' => ['per_hour', 'per_day', 'per_acre', 'per_job'], 'agricultural_services' => ['per_hour', 'per_day', 'per_acre', 'per_job']];
        $this->assertSame($expected, $options);
        foreach ($expected as $category => $units) {
            foreach (['per_item', 'per_hour', 'per_day', 'per_acre', 'per_job', 'unknown'] as $unit) {
                $response = $this->putJson(self::LISTINGS.'/'.$id, [...self::DRAFT, 'category' => $category, 'billing_unit' => $unit]);
                if (in_array($unit, $units, true)) {
                    $response->assertOk()->assertJsonPath('data.billing_unit', $unit);
                } else {
                    $response->assertUnprocessable()->assertJsonValidationErrors('billing_unit');
                }
            }
        }
        $this->assertDatabaseCount('listings', 1);
        $this->putJson(self::LISTINGS.'/'.$id, [...self::DRAFT, 'billing_unit' => null])->assertUnprocessable();
        $this->actor(User::PROVIDER);
        $this->putJson(self::LISTINGS.'/'.$id, self::DRAFT)->assertNotFound();
        $this->actor(User::FARMER);
        $this->postJson(self::LISTINGS, self::DRAFT)->assertForbidden();
        $this->assertSame($provider->id, Listing::firstOrFail()->user_id);
    }

    public function test_report_intake_records_an_allegation_once_and_allows_fresh_submissions(): void
    {
        $owner = $this->actor(User::PROVIDER);
        $id = $this->postJson(self::LISTINGS, [...self::DRAFT, 'publish' => true])->assertCreated()->json('data.id');
        $draft = $this->postJson(self::LISTINGS, self::DRAFT)->assertCreated()->json('data.id');
        $actor = $this->actor(User::FARMER);
        $input = ['target_type' => 'listing', 'target_id' => $id, 'reason' => 'spam', 'submission_key' => (string) Str::uuid()];
        $report = $this->postJson(self::REPORTS, $input)->assertCreated()->json('data.id');
        $this->postJson(self::REPORTS, $input)->assertOk()->assertJsonPath('data.id', $report);
        $this->postJson(self::REPORTS, [...$input, 'reason' => 'other'])->assertConflict();
        $this->assertDatabaseCount('market_report_intakes', 1);
        $this->assertDatabaseHas('market_report_intakes', ['report_id' => $report, 'actor_id' => $actor->id]);
        $this->assertDatabaseHas('market_reports', ['reporter_id' => $actor->id, 'target_id' => $id, 'reason' => 'spam', 'explanation' => null]);
        foreach (['suspected_fraud', 'misleading_information', 'abusive_or_inappropriate_content', 'spam', 'other'] as $reason) {
            $this->postJson(self::REPORTS, [...$input, 'reason' => $reason, 'explanation' => 'More detail', 'submission_key' => (string) Str::uuid()])->assertCreated();
        }
        $this->assertDatabaseCount('market_reports', 6);
        $this->assertDatabaseCount('market_report_intakes', 6);
        $this->postJson(self::REPORTS, [...$input, 'reason' => 'unlisted'])->assertUnprocessable();
        $this->postJson(self::REPORTS, [...$input, 'target_id' => $draft, 'submission_key' => (string) Str::uuid()])->assertNotFound();
        $this->postJson(self::REPORTS, [...$input, 'target_type' => 'user', 'target_id' => $owner->id, 'submission_key' => (string) Str::uuid()])->assertCreated();
        $this->assertDatabaseHas('listings', ['id' => $id, 'status' => 'active']);
        $this->assertDatabaseHas('users', ['id' => $owner->id, 'account_status' => 'active']);
    }

    public function test_listing_photos_are_private_validated_and_retryable(): void
    {
        Storage::fake('local');
        $owner = $this->actor(User::PROVIDER);
        $id = $this->postJson(self::LISTINGS, self::DRAFT)->assertCreated()->json('data.id');
        $url = "/api/v1/marketplace/listings/$id/images";
        $png = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jKJkAAAAASUVORK5CYII=');
        $upload = fn ($key, $bytes) => $this->postJson($url, ['image' => UploadedFile::fake()->createWithContent('image.png', $bytes), 'upload_key' => $key]);
        $key = (string) Str::uuid();
        $image = $upload($key, $png)->assertCreated()->json('data.id');
        $upload($key, $png)->assertOk()->assertJsonPath('data.id', $image);
        $upload((string) Str::uuid(), 'invalid')->assertUnprocessable();
        $upload((string) Str::uuid(), $png.str_repeat(' ', 2097153))->assertUnprocessable();
        for ($n = 1; $n < 5; $n++) {
            $upload((string) Str::uuid(), $png)->assertCreated();
        }
        $upload((string) Str::uuid(), $png)->assertUnprocessable();
        $farmer = $this->actor(User::FARMER);
        $this->get("$url/$image")->assertNotFound();
        $this->deleteJson("$url/$image")->assertNotFound();
        Sanctum::actingAs($owner);
        $this->putJson(self::LISTINGS.'/'.$id, [...self::DRAFT, 'publish' => true])->assertOk();
        Sanctum::actingAs($farmer);
        $this->get("$url/$image")->assertOk()->assertHeader('content-type', 'image/png');
        $this->getJson('/api/v1/marketplace/listings')->assertJsonCount(5, 'data.0.image_ids')->assertJsonMissingPath('data.0.path');
        Listing::whereKey($id)->update(['status' => 'paused']);
        $this->get("$url/$image")->assertNotFound();
    }

    public function test_enquiry_close_requires_response_confirmation_and_participation_and_preserves_first_closer(): void
    {
        $owner = $this->actor(User::PROVIDER);
        $id = $this->postJson(self::LISTINGS, [...self::DRAFT, 'publish' => true])->assertCreated()->json('data.id');
        $sender = $this->actor(User::FARMER);
        foreach ([$sender, $owner] as $closer) {
            Sanctum::actingAs($sender);
            $enquiry = $this->postJson("/api/v1/marketplace/listings/$id/enquiries", ['message' => 'When?', 'submission_key' => (string) Str::uuid()])->assertCreated()->json('data.id');
            $url = "/api/v1/marketplace/enquiries/$enquiry";
            $this->postJson("$url/close", ['confirmed' => true])->assertConflict();
            Sanctum::actingAs($owner);
            $this->postJson("$url/respond", ['response' => 'Friday'])->assertOk();
            $this->actor(User::FARMER);
            $this->postJson("$url/close", ['confirmed' => true])->assertNotFound();
            Sanctum::actingAs($closer);
            $this->postJson("$url/close", [])->assertUnprocessable();
            $closed = $this->postJson("$url/close", ['confirmed' => true])->assertOk()->assertJsonPath('data.closed_by', $closer->id)
                ->assertJsonPath('data.status', 'closed')->assertJsonPath('data.message', 'When?')->assertJsonPath('data.response', 'Friday')->json('data.closed_at');
            $this->assertNotNull($closed);
            $this->travel(1)->minute();
            Sanctum::actingAs($closer->id === $owner->id ? $sender : $owner);
            $this->postJson("$url/close", ['confirmed' => true])->assertOk()->assertJsonPath('data.closed_at', $closed)->assertJsonPath('data.closed_by', $closer->id);
            Sanctum::actingAs($owner);
            $this->postJson("$url/respond", ['response' => 'Friday'])->assertConflict();
        }
        $this->assertDatabaseCount('crop_offers', 0);
        $this->assertDatabaseCount('expenses', 0);
    }

    public function test_offer_reports_require_a_party_to_the_real_offer(): void
    {
        $farmer = $this->actor(User::FARMER);
        $listing = DB::table('listings')->insertGetId(['user_id' => $farmer->id, 'category' => 'crop', 'title' => 'Wheat', 'location' => 'Farm', 'status' => 'closed']);
        $provider = $this->actor(User::PROVIDER);
        $offer = DB::table('crop_offers')->insertGetId(['listing_id' => $listing, 'provider_id' => $provider->id, 'source' => 'in_app', 'status' => 'declined',
            'quantity' => '1', 'unit' => 'maund', 'quantity_kg' => '40.000', 'price_pkr' => '4500.00', 'price_basis' => 'per_maund', 'expires_at' => now()]);
        $input = ['target_type' => 'offer', 'target_id' => $offer, 'reason' => 'other', 'submission_key' => (string) Str::uuid()];
        Sanctum::actingAs($farmer);
        $this->getJson("/api/v1/marketplace/report-targets/offer/$offer")->assertOk()->assertJsonPath('data.label', 'Wheat');
        $this->postJson(self::REPORTS, $input)->assertCreated();
        $this->actor(User::PROVIDER);
        $this->getJson("/api/v1/marketplace/report-targets/offer/$offer")->assertNotFound();
        $this->postJson(self::REPORTS, $input)->assertNotFound();
        $this->assertDatabaseCount('market_report_intakes', 1);
    }

    public function test_enquiry_receipts_visibility_and_notifications_for_provider_listings(): void
    {
        $provider = $this->actor(User::PROVIDER);
        $provider->forceFill(['contact_visibility' => 'deal_contacts'])->save();
        $id = $this->postJson(self::LISTINGS, [...self::DRAFT, 'publish' => true])->assertCreated()->json('data.id');
        $listing = "/api/v1/marketplace/listings/$id";
        $inbox = '/api/v1/marketplace/enquiries';
        $sender = $this->actor(User::FARMER);
        $this->getJson($listing)->assertOk()->assertJsonMissingPath('data.contact_phone');
        $request = ['message' => 'When is it available?', 'submission_key' => (string) Str::uuid()];
        $this->postJson("$listing/enquiries", [...$request, 'quantity' => '1', 'unit' => 'kg'])->assertUnprocessable();
        $enquiry = $this->postJson("$listing/enquiries", $request)->assertCreated()->json('data.id');
        $this->postJson("$listing/enquiries", $request)->assertOk()->assertJsonPath('data.id', $enquiry);
        $this->getJson($listing)->assertJsonPath('data.contact_phone', $provider->phone);
        $this->postJson("$inbox/$enquiry/respond", ['response' => 'Yes'])->assertNotFound();
        $this->actor(User::FARMER);
        $this->getJson("$inbox/$enquiry")->assertNotFound();
        $this->getJson($listing)->assertJsonMissingPath('data.contact_phone');
        Sanctum::actingAs($provider);
        $this->getJson("$inbox?direction=incoming")->assertJsonCount(1, 'data');
        $this->postJson("$inbox/$enquiry/respond", ['response' => 'Tomorrow'])->assertOk();
        $this->postJson("$inbox/$enquiry/respond", ['response' => 'Tomorrow'])->assertOk();
        $this->assertDatabaseHas('market_notifications', ['recipient_id' => $provider->id, 'event' => 'enquiry_received', 'target_id' => $enquiry]);
        $this->assertDatabaseCount('market_notifications', 1);
        Sanctum::actingAs($sender);
        $this->getJson("$inbox/$enquiry")->assertJsonPath('data.status', 'responded')->assertJsonPath('data.response', 'Tomorrow');
        $this->assertDatabaseCount('crop_offers', 0);
    }

    public function test_saved_search_rechecks_visibility_and_report_audit_rolls_back_atomically(): void
    {
        $this->actor(User::PROVIDER);
        $id = $this->postJson(self::LISTINGS, [...self::DRAFT, 'publish' => true])->assertCreated()->json('data.id');
        $farmer = $this->actor(User::FARMER);
        $path = '/api/v1/marketplace/listings';
        $this->putJson("$path/$id/favourite", ['saved' => true])->assertOk();
        $this->putJson("$path/$id/favourite", ['saved' => true])->assertOk();
        $this->getJson("$path?saved=1&q=Thresh")->assertOk()->assertJsonPath('data.0.favourite', true);
        $this->getJson("$path?saved=1&q=Other")->assertOk()->assertJsonCount(0, 'data');
        $this->assertDatabaseCount('listing_favourites', 1);
        DB::connection()->beforeExecuting(function (string $sql) {
            if (str_starts_with($sql, 'insert into') && str_contains($sql, 'market_report_intakes')) {
                throw new \RuntimeException('Simulated audit write failure');
            }
        });
        $this->postJson(self::REPORTS, ['target_type' => 'listing', 'target_id' => $id, 'reason' => 'other', 'submission_key' => (string) Str::uuid()])->assertInternalServerError();
        $this->assertDatabaseMissing('market_reports', ['reporter_id' => $farmer->id]);
        Listing::whereKey($id)->update(['expires_at' => now()]);
        $this->getJson("$path?saved=1")->assertOk()->assertJsonCount(0, 'data');
        $this->putJson("$path/$id/favourite", ['saved' => true])->assertNotFound();
    }
}
