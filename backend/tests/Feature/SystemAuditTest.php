<?php

namespace Tests\Feature;

use App\Models\AppNotification;
use App\Models\Auction;
use App\Models\Brand;
use App\Models\CarRequest;
use App\Models\Category;
use App\Models\Rental;
use App\Models\Showroom;
use App\Models\SubscriptionPlan;
use App\Models\User;
use App\Models\Vehicle;
use App\Models\VehicleModel;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SystemAuditTest extends TestCase
{
    use RefreshDatabase;

    public function test_all_filament_admin_routes_render_with_200_and_block_non_admins(): void
    {
        $admin = User::create([
            'name' => 'Admin User',
            'email' => 'admin@carmall.ly',
            'phone' => '0910000001',
            'password' => bcrypt('password123'),
            'account_type' => 'admin',
            'is_active' => true,
        ]);

        $regularUser = User::create([
            'name' => 'Regular User',
            'email' => 'user@carmall.ly',
            'phone' => '0910000002',
            'password' => bcrypt('password123'),
            'account_type' => 'user',
            'is_active' => true,
        ]);

        // Non-admin must receive 403 on /admin
        $this->actingAs($regularUser)->get('/admin')->assertStatus(403);

        // Seed sample records for every resource so tables, widgets, and edit pages render real rows
        $category = Category::create(['name' => 'سيارات دفع رباعي', 'type' => 'cars']);
        $brand = Brand::create(['name' => 'تويوتا', 'category_type' => 'cars', 'sort_order' => 1, 'is_active' => true]);
        $vModel = VehicleModel::create(['brand_id' => $brand->id, 'name' => 'لاندكروزر', 'is_active' => true]);
        $showroom = Showroom::create(['user_id' => $regularUser->id, 'name' => 'معرض النخبة', 'is_active' => true]);
        $wallet = Wallet::create(['user_id' => $regularUser->id, 'available_balance' => 15000, 'held_balance' => 5000]);

        $vehicle = Vehicle::create([
            'category_id' => $category->id,
            'user_id' => $regularUser->id,
            'showroom_id' => $showroom->id,
            'ad_title' => 'تويوتا لاندكروزر 2024',
            'make' => 'تويوتا',
            'model' => 'لاندكروزر',
            'year' => 2024,
            'price' => 250000,
            'daily_rent_price' => 500,
            'status' => 'available',
            'is_auction' => true,
            'is_for_rent' => true,
        ]);

        $auction = Auction::create([
            'vehicle_id' => $vehicle->id,
            'seller_id' => $regularUser->id,
            'status' => 'live',
            'start_price' => 200000,
            'current_bid' => 200000,
            'step_value' => 2500,
            'deposit_amount' => 5000,
            'buyer_commission' => 1.0,
            'seller_commission' => 2.0,
            'starts_at' => now()->subHour(),
            'ends_at' => now()->addHours(3),
        ]);

        $rental = Rental::create([
            'vehicle_id' => $vehicle->id,
            'user_id' => $regularUser->id,
            'start_date' => now()->addDay()->toDateString(),
            'end_date' => now()->addDays(3)->toDateString(),
            'total_price' => 1000,
            'status' => 'active',
        ]);

        $plan = SubscriptionPlan::create([
            'name_ar' => 'الباقة الذهبية',
            'slug' => 'gold-plan',
            'account_type' => 'individual',
            'price' => 100,
            'duration_days' => 30,
            'is_active' => true,
        ]);

        AppNotification::create([
            'title' => 'اختبار',
            'body' => 'رسالة اختبار',
            'type' => 'broadcast',
            'sound' => 'notification_chime',
        ]);

        CarRequest::create([
            'user_id' => $regularUser->id,
            'user_name' => $regularUser->name,
            'user_phone' => $regularUser->phone,
            'make' => 'تويوتا',
            'model' => 'كامري',
            'budget' => 80000,
            'city' => 'طرابلس',
            'status' => 'open',
        ]);

        $routes = [
            '/admin',
            '/admin/auctions',
            '/admin/auctions/create',
            "/admin/auctions/{$auction->id}/edit",
            '/admin/vehicles',
            '/admin/vehicles/create',
            "/admin/vehicles/{$vehicle->id}/edit",
            '/admin/users',
            '/admin/users/create',
            "/admin/users/{$regularUser->id}/edit",
            '/admin/showrooms',
            '/admin/showrooms/create',
            "/admin/showrooms/{$showroom->id}/edit",
            '/admin/rentals',
            '/admin/rentals/create',
            "/admin/rentals/{$rental->id}/edit",
            '/admin/wallets',
            '/admin/wallets/create',
            "/admin/wallets/{$wallet->id}/edit",
            '/admin/subscriptions',
            '/admin/subscriptions/create',
            "/admin/subscriptions/{$plan->id}/edit",
            '/admin/brands',
            '/admin/brands/create',
            "/admin/brands/{$brand->id}/edit",
            '/admin/categories',
            '/admin/categories/create',
            "/admin/categories/{$category->id}/edit",
            '/admin/vehicle-models',
            '/admin/vehicle-models/create',
            "/admin/vehicle-models/{$vModel->id}/edit",
            '/admin/notifications',
            '/admin/notifications/create',
            '/admin/car-requests',
            '/admin/reports',
            '/admin/wallet-deposit-requests',
        ];

        $failures = [];
        foreach ($routes as $uri) {
            $res = $this->actingAs($admin)->get($uri);
            if ($res->status() !== 200) {
                $failures[$uri] = $res->status() . ' ' . substr(strip_tags($res->getContent()), 0, 300);
            }
        }

        $this->assertEmpty($failures, 'Failed Filament routes: ' . json_encode($failures, JSON_UNESCAPED_UNICODE));
    }

    public function test_insurance_deposit_bidding_timer_and_settlement_edge_cases(): void
    {
        $seller = User::create([
            'name' => 'Seller',
            'email' => 'seller@carmall.ly',
            'phone' => '0911111111',
            'password' => bcrypt('password123'),
            'account_type' => 'user',
            'is_active' => true,
        ])->fresh();
        $bidderWinner = User::create([
            'name' => 'Winner Bidder',
            'email' => 'b1@carmall.ly',
            'phone' => '0912222222',
            'password' => bcrypt('password123'),
            'account_type' => 'user',
            'is_active' => true,
        ])->fresh();
        $bidderLoser = User::create([
            'name' => 'Loser Bidder',
            'email' => 'b2@carmall.ly',
            'phone' => '0913333333',
            'password' => bcrypt('password123'),
            'account_type' => 'user',
            'is_active' => true,
        ])->fresh();
        $depositOnlyUser = User::create([
            'name' => 'Deposit Only User',
            'email' => 'b3@carmall.ly',
            'phone' => '0914444444',
            'password' => bcrypt('password123'),
            'account_type' => 'user',
            'is_active' => true,
        ])->fresh();

        // Fund wallets
        Wallet::create(['user_id' => $bidderWinner->id, 'available_balance' => 20000, 'held_balance' => 0]);
        Wallet::create(['user_id' => $bidderLoser->id, 'available_balance' => 20000, 'held_balance' => 0]);
        Wallet::create(['user_id' => $depositOnlyUser->id, 'available_balance' => 6000, 'held_balance' => 0]);

        $cat = Category::create(['name' => 'Cars', 'type' => 'cars']);
        $vehicle = Vehicle::create([
            'category_id' => $cat->id,
            'user_id' => $seller->id,
            'ad_title' => 'Ford Raptor 2024',
            'make' => 'Ford',
            'model' => 'Raptor',
            'year' => 2024,
            'price' => 100000,
            'status' => 'available',
            'is_auction' => true,
        ]);

        $originalEndsAt = now()->addHours(3);
        $auction = Auction::create([
            'vehicle_id' => $vehicle->id,
            'seller_id' => $seller->id,
            'status' => 'live',
            'start_price' => 100000,
            'current_bid' => 100000,
            'step_value' => 1000,
            'deposit_amount' => 5000,
            'starts_at' => now()->subMinutes(10),
            'ends_at' => $originalEndsAt,
        ]);

        // 1. Deposit-only user pays deposit via API
        $depRes = $this->actingAs($depositOnlyUser, 'sanctum')
            ->postJson("/api/auctions/{$auction->id}/deposit");
        $depRes->assertStatus(200);
        $this->assertEquals(1000, (float) $depositOnlyUser->wallet->fresh()->available_balance);
        $this->assertEquals(5000, (float) $depositOnlyUser->wallet->fresh()->held_balance);

        // 2. Loser bids 100000 (first bid) when 3 hours remain -> ends_at MUST NOT shrink to 2 minutes!
        $bid1 = $this->actingAs($bidderLoser, 'sanctum')
            ->postJson("/api/auctions/{$auction->id}/bid", ['amount' => 100000]);
        $this->assertEquals(200, $bid1->status(), 'Bid1 failed: ' . json_encode($bid1->json(), JSON_UNESCAPED_UNICODE));

        $auctionAfterBid = $auction->fresh();
        $remainingMinutes = now()->diffInMinutes($auctionAfterBid->ends_at, false);
        $this->assertGreaterThan(150, $remainingMinutes, "Auction ends_at shrunk unexpectedly! Remaining minutes: {$remainingMinutes}");

        // 3. Winner bids 102000
        $bid2 = $this->actingAs($bidderWinner, 'sanctum')
            ->postJson("/api/auctions/{$auction->id}/bid", ['amount' => 102000]);
        $this->assertEquals(200, $bid2->status(), 'Bid2 failed: ' . json_encode($bid2->json(), JSON_UNESCAPED_UNICODE));

        // 4. Seller closes auction
        $endRes = $this->actingAs($seller, 'sanctum')
            ->postJson("/api/auctions/{$auction->id}/end");
        $endRes->assertStatus(200);

        // Check wallets after settlement:
        // Winner: deposit deducted (available=15000, held=0)
        $this->assertEquals(15000, (float) $bidderWinner->wallet->fresh()->available_balance);
        $this->assertEquals(0, (float) $bidderWinner->wallet->fresh()->held_balance);

        // Loser: deposit unfrozen (available=20000, held=0)
        $this->assertEquals(20000, (float) $bidderLoser->wallet->fresh()->available_balance);
        $this->assertEquals(0, (float) $bidderLoser->wallet->fresh()->held_balance);

        // Deposit-only user (paid deposit but never bid): MUST ALSO BE UNFROZEN (available=6000, held=0)!
        $this->assertEquals(6000, (float) $depositOnlyUser->wallet->fresh()->available_balance, 'Deposit-only user deposit was NOT refunded!');
        $this->assertEquals(0, (float) $depositOnlyUser->wallet->fresh()->held_balance, 'Deposit-only user held_balance remained frozen!');
    }

    public function test_all_api_endpoints_under_strict_eloquent_mode(): void
    {
        Category::create(['name' => 'سيارات', 'type' => 'cars']);
        Brand::create(['name' => 'فورد', 'category_type' => 'cars', 'sort_order' => 1, 'is_active' => true]);

        // 1. Register & Login
        $reg = $this->postJson('/api/register', [
            'name' => 'أحمد الليبي',
            'email' => 'ahmed@carmall.ly',
            'phone' => '0915555555',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
        ]);
        $this->assertContains($reg->status(), [200, 201], 'Register failed: ' . $reg->getContent());
        $token = $reg->json('access_token');
        $this->assertNotEmpty($token);

        $headers = ['Authorization' => "Bearer {$token}"];

        // 2. Wallet deposit & withdraw & show
        $this->postJson('/api/wallet/deposit', ['amount' => 10000, 'method' => 'card'], $headers)->assertStatus(200);
        $this->postJson('/api/wallet/withdraw', ['amount' => 2000, 'bank_account' => 'LY001'], $headers)->assertStatus(200);
        $wRes = $this->getJson('/api/wallet', $headers)->assertStatus(200);
        $this->assertEquals(8000, (float) $wRes->json('wallet.available_balance'));

        // 3. Create Vehicle Ad, List, Show, Favorite, My Vehicles
        $vRes = $this->postJson('/api/vehicles', [
            'ad_title' => 'فورد رابتر 2024',
            'make' => 'فورد',
            'model' => 'رابتر',
            'year' => 2024,
            'price' => 180000,
            'city' => 'طرابلس',
        ], $headers);
        $this->assertContains($vRes->status(), [200, 201], 'Create vehicle failed: ' . $vRes->getContent());
        $vehicleId = $vRes->json('vehicle.id') ?? $vRes->json('data.id');

        $this->getJson('/api/vehicles')->assertStatus(200);
        $this->getJson("/api/vehicles/{$vehicleId}")->assertStatus(200);
        $this->getJson('/api/my-vehicles', $headers)->assertStatus(200);
        $this->postJson('/api/favorites/toggle', ['vehicle_id' => $vehicleId], $headers)->assertStatus(200);
        $this->getJson('/api/favorites', $headers)->assertStatus(200);

        // 4. Create Rental & Book Rental (by another user)
        $rRes = $this->postJson('/api/rentals', [
            'ad_title' => 'فورد برونكو للإيجار',
            'make' => 'فورد',
            'model' => 'برونكو',
            'year' => 2024,
            'daily_rent_price' => 300,
            'city' => 'طرابلس',
        ], $headers);
        $this->assertContains($rRes->status(), [200, 201], 'Create rental failed: ' . $rRes->getContent());
        $rentalVehicleId = $rRes->json('vehicle.id') ?? $rRes->json('data.id');

        // User-created vehicles/rentals start as pending until admin approval
        $this->assertEquals('pending', Vehicle::find($rentalVehicleId)->status);
        Vehicle::where('id', $rentalVehicleId)->update(['status' => 'approved']);

        $renter = User::create([
            'name' => 'مستأجر',
            'email' => 'renter@carmall.ly',
            'phone' => '0916666666',
            'password' => bcrypt('secret123'),
            'account_type' => 'user',
            'is_active' => true,
        ])->fresh();

        $bookRes = $this->actingAs($renter, 'sanctum')->postJson('/api/rentals/book', [
            'vehicle_id' => $rentalVehicleId,
            'start_date' => now()->addDay()->toDateString(),
            'end_date' => now()->addDays(4)->toDateString(),
        ]);
        $this->assertContains($bookRes->status(), [200, 201], 'Book rental failed: ' . $bookRes->getContent());
        $this->getJson('/api/rentals')->assertStatus(200);

        // 5. Conversations & Messages
        $user1Id = User::where('email', 'ahmed@carmall.ly')->value('id');
        $convRes = $this->actingAs($renter, 'sanctum')->postJson('/api/conversations/start', [
            'seller_id' => $user1Id,
            'vehicle_id' => $vehicleId,
        ]);
        $this->assertContains($convRes->status(), [200, 201], 'Start conversation failed: ' . $convRes->getContent());
        $convId = $convRes->json('conversation.id') ?? $convRes->json('data.id');
        $this->actingAs($renter, 'sanctum')->postJson("/api/conversations/{$convId}/messages", ['body' => 'السلام عليكم'])->assertStatus(201);
        $this->actingAs($renter, 'sanctum')->getJson("/api/conversations/{$convId}/messages")->assertStatus(200);

        // 6. Car Requests & Offers & Subscriptions & Showrooms & Notifications
        $crRes = $this->postJson('/api/car-requests', [
            'make' => 'فورد',
            'model' => 'موستانج',
            'year_from' => 2022,
            'budget' => 120000,
            'city' => 'طرابلس',
        ], $headers);
        $this->assertContains($crRes->status(), [200, 201], 'Car request failed: ' . $crRes->getContent());

        $plan = SubscriptionPlan::create([
            'name_ar' => 'باقة المعارض',
            'slug' => 'showroom-vip',
            'account_type' => 'showroom',
            'price' => 500,
            'duration_days' => 30,
            'is_active' => true,
        ]);
        $ahmed = User::where('email', 'ahmed@carmall.ly')->firstOrFail();
        // Individual user must be blocked from the 450 LYD Showroom VIP plan (Item 12)
        $this->actingAs($ahmed, 'sanctum')->postJson('/api/subscriptions/subscribe', ['plan_id' => $plan->id])->assertStatus(403);
        // Promote to showroom account -> must succeed
        $ahmed->update(['account_type' => 'showroom']);
        $subRes = $this->actingAs($ahmed, 'sanctum')->postJson('/api/subscriptions/subscribe', ['plan_id' => $plan->id]);
        $this->assertEquals(200, $subRes->status(), 'Subscribe failed: ' . $subRes->getContent());

        // New metadata, settings, showroom, and notification sound endpoints (Items 4, 5, 6, 13, 16)
        $this->getJson('/api/metadata/countries')->assertStatus(200);
        $this->getJson('/api/metadata/settings')
            ->assertStatus(200)
            ->assertJsonPath('support_phone', '+218 91-4126646')
            ->assertJsonPath('bank_account_number', '106005329590011')
            ->assertJsonPath('bank_iban', 'LY37005106106005329590011');
        $this->actingAs($ahmed, 'sanctum')->getJson('/api/my-showroom')->assertStatus(200);
        $this->actingAs($ahmed, 'sanctum')->postJson('/api/user/notification-sound', [
            'notification_sound' => 'auction_bell',
        ])->assertStatus(200);

        // Deep link Open Graph preview & store fallback routes (Item 17)
        $this->get("/v/{$vehicleId}")->assertStatus(200)->assertSee('og:title', false);
        $this->get('/.well-known/assetlinks.json')->assertStatus(200);
        $this->get('/.well-known/apple-app-site-association')->assertStatus(200);

        $this->getJson('/api/showrooms')->assertStatus(200);
        $this->actingAs($ahmed, 'sanctum')->postJson('/api/notifications/read-all')->assertStatus(200);

        // 7. Store moderation, FCM token, Wallet deposit request & Apple Sign-In
        $this->actingAs($ahmed, 'sanctum')->postJson('/api/user/fcm-token', [
            'fcm_token' => 'test_fcm_token_12345',
            'platform' => 'ios',
        ])->assertStatus(200);

        $this->actingAs($ahmed, 'sanctum')->postJson('/api/wallet/deposit-request', [
            'amount' => 5000,
            'payment_method' => 'حوالة مصرفية',
            'reference_number' => 'REF-9988',
        ])->assertStatus(201);

        $this->actingAs($ahmed, 'sanctum')->postJson('/api/reports', [
            'vehicle_id' => $vehicleId,
            'reason' => 'محتوى مخالف',
        ])->assertStatus(201);

        $this->actingAs($ahmed, 'sanctum')->postJson("/api/users/{$renter->id}/block")->assertStatus(200);

        $appleRes = $this->postJson('/api/auth/apple', [
            'identity_token' => 'header.eyJpc3MiOiJodHRwczovL2FwcGxlaWQuYXBwbGUuY29tIiwic3ViIjoiYXBwbGVfdXNlcl8xIiwiZW1haWwiOiJhcHBsZUBjYXJtYWxsLmx5In0=.sig',
            'apple_id' => 'apple_user_1',
            'name' => 'Apple Reviewer',
        ]);
        $this->assertEquals(200, $appleRes->status(), 'Apple Auth failed: ' . $appleRes->getContent());
    }

    public function test_store_compliance_legal_and_child_safety_pages_return_200(): void
    {
        foreach (['/privacy-policy', '/terms', '/child-safety', '/delete-account'] as $path) {
            $res = $this->get($path);
            $res->assertStatus(200);
            $res->assertSee('images/logo.png');
        }
    }

    public function test_image_upload_serving_normalization_and_admin_sync(): void
    {
        \Illuminate\Support\Facades\Storage::fake('public');

        $user = User::create([
            'name' => 'Seller Sync Test',
            'email' => 'seller-sync@carmall.ly',
            'phone' => '0918888888',
            'password' => bcrypt('password123'),
            'account_type' => 'user',
            'is_active' => true,
        ]);
        $category = Category::create(['name' => 'سيارات اختبار', 'type' => 'cars']);

        // 1. Upload image via /api/media/upload
        $file = \Illuminate\Http\UploadedFile::fake()->image('car_front.jpg', 640, 480);
        $uploadRes = $this->actingAs($user, 'sanctum')->post('/api/media/upload', [
            'folder' => 'vehicles',
            'image' => $file,
        ]);
        $uploadRes->assertStatus(201);
        $relPath = $uploadRes->json('paths.0');
        $fullUrl = $uploadRes->json('urls.0');

        $this->assertNotEmpty($relPath);
        $this->assertStringStartsWith('vehicles/', $relPath);
        $this->assertStringContainsString('/api/media-stream?path=', $fullUrl);
        \Illuminate\Support\Facades\Storage::disk('public')->assertExists($relPath);
        $this->assertFileExists(public_path('uploads/' . $relPath));

        // 2. Create vehicle passing full HTTP URL (and old /storage/ style URL) -> must normalize to relative path in DB
        $createRes = $this->actingAs($user, 'sanctum')->postJson('/api/vehicles', [
            'category_id' => $category->id,
            'ad_title' => 'مرسيدس اختبار المزامنة',
            'make' => 'مرسيدس بنز',
            'model' => 'E200',
            'year' => 2024,
            'price' => 180000,
            'exterior_color' => 'أسود',
            'interior_color' => 'بيج',
            'engine_capacity' => '2.0L',
            'license_status' => 'مرخص',
            'technical_features' => ['كاميرا 360°'],
            'advertiser_info' => ['name' => 'خالد', 'phone' => '0918888888', 'price_option' => 'قابل للتفاوض'],
            'images' => [$fullUrl],
        ]);
        $createRes->assertStatus(201);
        $vehicleId = $createRes->json('data.id');

        $vehicle = Vehicle::findOrFail($vehicleId);
        // Stored as clean relative path for Filament FileUpload::disk('public')
        $this->assertSame([$relPath], $vehicle->images);
        // Appended image_urls returns full working /api/media-stream URL with cache-busting ?v=
        $this->assertStringContainsString('/api/media-stream?path=', $vehicle->image_urls[0]);

        // 3. Both direct PHP media endpoints serve the uploaded file (works without symlink on shared hosting)
        $this->get('/api/media-stream?path=' . urlencode($relPath))->assertStatus(200);
        $this->get('/api/media/file/' . $relPath)->assertStatus(200);
        // Path traversal must be rejected
        $this->get('/api/media-stream?path=../.env')->assertStatus(404);
        $this->get('/api/media/file/../.env')->assertStatus(404);

        // 4. Simulate Filament admin updating title, specs, and adding a second relative image
        $vehicle->update([
            'ad_title' => 'مرسيدس E200 بعد تعديل الإدارة',
            'price' => 175000,
            'status' => 'approved',
            'is_for_rent' => true,
            'daily_rent_price' => 450,
            'images' => [$relPath, 'vehicles/admin_added.jpg'],
        ]);

        // Verify same-day rental booking succeeds without timezone rejection
        $this->actingAs($user, 'sanctum')->postJson('/api/rentals/book', [
            'vehicle_id' => $vehicleId,
            'start_date' => now()->toDateString(),
            'end_date' => now()->addDays(2)->toDateString(),
        ])->assertStatus(201);

        // Vehicle details reflect updated title, price, specs, and image_urls immediately
        $showVehicle = $this->getJson("/api/vehicles/{$vehicleId}")->assertStatus(200);
        $showVehicle->assertJsonPath('vehicle.ad_title', 'مرسيدس E200 بعد تعديل الإدارة');
        $showVehicle->assertJsonPath('vehicle.price', 175000);
        $this->assertCount(2, $showVehicle->json('vehicle.image_urls'));

        // Rental details reflect updated vehicle immediately
        $showRental = $this->getJson("/api/rentals/{$vehicleId}")->assertStatus(200);
        $showRental->assertJsonPath('data.ad_title', 'مرسيدس E200 بعد تعديل الإدارة');
        $this->assertCount(2, $showRental->json('data.image_urls'));

        // Auction details return full updated vehicle & image_urls
        $auction = Auction::create([
            'vehicle_id' => $vehicleId,
            'seller_id' => $user->id,
            'status' => 'live',
            'start_price' => 150000,
            'current_bid' => 150000,
            'step_value' => 1000,
            'deposit_amount' => 3000,
            'starts_at' => now()->subHour(),
            'ends_at' => now()->addHours(4),
        ]);
        $showAuction = $this->getJson("/api/auctions/{$auction->id}")->assertStatus(200);
        $showAuction->assertJsonPath('auction.vehicle.ad_title', 'مرسيدس E200 بعد تعديل الإدارة');
        $this->assertCount(2, $showAuction->json('auction.image_urls'));
    }
}
