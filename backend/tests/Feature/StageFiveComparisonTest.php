<?php

namespace Tests\Feature;

use App\Models\User;
use App\Services\OfferComparison;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class StageFiveComparisonTest extends TestCase
{
    use RefreshDatabase;

    public function test_comparison_ranks_only_live_owned_proposals_without_writing_stock_or_history(): void
    {
        $user = fn ($role, $phone) => User::create(['name' => 'QA', 'phone' => $phone, 'password' => 'fixture', 'role' => $role, 'account_status' => 'active']);
        $farmer = $user(User::FARMER, '03010000001');
        $provider = $user(User::PROVIDER, '03010000002');
        $listing = DB::table('listings')->insertGetId(['user_id' => $farmer->id, 'title' => 'Local grain', 'location' => 'QA', 'category' => 'crop', 'status' => 'active', 'expires_at' => now()->addDay()]);
        $base = ['listing_id' => $listing, 'provider_id' => $provider->id, 'source' => 'in_app', 'status' => 'proposed', 'quantity' => '100', 'unit' => 'maund', 'quantity_kg' => '4000.000', 'price_pkr' => '3000', 'price_basis' => 'per_maund', 'expires_at' => now()->addHour()];
        $costs = ['transport' => '15000', 'packaging' => '0', 'commission' => '0', 'loading_unloading' => '0', 'other' => '0'];
        $add = fn ($changes, $lines) => DB::table('crop_offers')->insertGetId(array_merge($base, $changes, ['estimated_costs' => json_encode($lines)]));
        $a = $add([], $costs);
        $b = $add(['price_pkr' => '3100'], array_merge($costs, ['transport' => '30000']));
        $c = $add(['source' => 'manual', 'provider_id' => null], array_merge($costs, ['transport' => null]));
        $tie = $add(['price_basis' => 'per_kg', 'price_pkr' => '75', 'unit' => 'kg', 'quantity' => '4000'], $costs);
        $add(['expires_at' => now()->subMinute()], $costs);
        $add(['status' => 'accepted'], $costs);
        $url = "/api/v1/marketplace/listings/$listing/comparison";
        Sanctum::actingAs($provider);
        $this->getJson($url)->assertForbidden();
        Sanctum::actingAs($user(User::FARMER, '03010000003'));
        $this->getJson($url)->assertNotFound();
        Sanctum::actingAs($farmer);
        $this->getJson($url)->assertOk()->assertJsonCount(3, 'data.complete')->assertJsonCount(1, 'data.incomplete')
            ->assertJsonPath('data.complete.0.id', $a)->assertJsonPath('data.complete.0.net_pkr', '285000.00')->assertJsonPath('data.complete.0.net_per_maund_pkr', '2850.00')
            ->assertJsonPath('data.complete.0.tied', true)->assertJsonPath('data.complete.1.id', $tie)->assertJsonPath('data.complete.1.rank', 1)
            ->assertJsonPath('data.complete.2.id', $b)->assertJsonPath('data.complete.2.net_pkr', '280000.00')
            ->assertJsonPath('data.incomplete.0.id', $c)->assertJsonPath('data.incomplete.0.rank', null)->assertJsonPath('data.incomplete.0.missing.0', 'transport')
            ->assertJsonPath('data.incomplete.0.maximum_pkr', '300000.00')->assertJsonPath('data.incomplete.0.could_match_or_lead', true);
        $this->getJson($url.'?ids%5B0%5D='.$b)->assertJsonCount(1, 'data.complete')->assertJsonPath('data.complete.0.id', $b);
        $this->assertDatabaseCount('crop_offer_history', 0);
        $this->assertDatabaseCount('market_notifications', 0);
        $this->assertSame(1, DB::table('crop_offers')->where('status', 'accepted')->count());
    }

    public function test_percentage_and_rank_use_exact_values_before_display_rounding(): void
    {
        $calc = app(OfferComparison::class);
        $row = fn ($id, $kg, $price, $pct) => (object) ['id' => $id, 'quantity_kg' => $kg, 'quantity' => $kg, 'unit' => 'kg', 'price_basis' => 'per_kg', 'price_pkr' => $price, 'source' => 'manual',
            'estimated_costs' => json_encode(['commission_pct' => $pct, 'transport' => '0', 'loading_unloading' => '0', 'other' => '0', 'packaging' => '0'])];
        $r = $calc->calculate([$row(1, '301333.000', '1', '3'), $row(2, '1.001', '1', '0'), $row(3, '1.002', '1', '0')])['complete'];
        $this->assertSame('9039.99', $r[0]['costs']['commission']);
        $this->assertSame('292293.01', $r[0]['net_pkr']);
        $this->assertSame([1, 3, 2], array_column($r, 'id'));
        $this->assertSame('1.00',$r[1]['net_pkr']);
        $this->assertSame('1.00',$r[2]['net_pkr']);
        $this->assertFalse($r[1]['tied']);
    }
}
