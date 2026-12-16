<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\Vehicle;
use App\Models\Category;
use App\Models\User;
use App\Models\Auction;
use App\Models\Bid;
use App\Models\Rental;
use Carbon\Carbon;

class VehicleSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $admin = User::firstOrCreate(
            ['email' => 'admin@carmall.com'],
            [
                'name' => 'مدير النظام',
                'password' => bcrypt('password123'),
                'account_type' => 'admin',
                'phone' => '+218910000001',
                'is_active' => true,
            ]
        );

        $seller = User::firstOrCreate(
            ['email' => 'dealer@carmall.com'],
            [
                'name' => 'معرض القمة للسيارات',
                'password' => bcrypt('password123'),
                'account_type' => 'showroom',
                'phone' => '+218910000002',
                'is_active' => true,
            ]
        );

        $bidder1 = User::firstOrCreate(
            ['email' => 'bidder1@carmall.com'],
            [
                'name' => 'سالم المريمي (مزايد)',
                'password' => bcrypt('password123'),
                'account_type' => 'user',
                'phone' => '+218910000003',
                'is_active' => true,
            ]
        );

        $bidder2 = User::firstOrCreate(
            ['email' => 'bidder2@carmall.com'],
            [
                'name' => 'عمر الزنتاني',
                'password' => bcrypt('password123'),
                'account_type' => 'user',
                'phone' => '+218910000004',
                'is_active' => true,
            ]
        );

        $catCars = Category::where('name', 'سيارات خاصة')->first() ?? Category::create(['name' => 'سيارات خاصة', 'type' => 'cars']);

        // 1. مزاد نشط الآن: فورد موستانج GT 2024
        $v1 = Vehicle::updateOrCreate(
            ['ad_title' => 'فورد موستانج GT 5.0 V8 إصدار خاص 2024'],
            [
                'category_id' => $catCars->id,
                'make' => 'فورد',
                'model' => 'موستانج',
                'year' => 2024,
                'price' => 145000,
                'mileage' => 4500,
                'condition' => 'جديد',
                'body_type' => 'كوبيه',
                'exterior_color' => 'أحمر ميتاليك',
                'interior_color' => 'أسود',
                'engine_capacity' => '5.0',
                'fuel_type' => 'بنزين',
                'transmission' => 'اوتوماتيك',
                'license_status' => 'سارية',
                'regional_specs' => 'مواصفات خليجية',
                'sub_category' => 'مزادات السيارات',
                'main_category' => 'private_cars',
                'country' => 'ليبيا',
                'neighborhood' => 'السياحية، طرابلس',
                'internal_features' => ['شاشة لمس', 'بلوتوث', 'شاشة وسائط', 'أوامر صوتية', 'نظام ملاحة / خرائط', 'مكيف هواء', 'تحكم مقود', 'مقاعد جلد'],
                'external_features' => ['مصابيح ليد', 'جنوط رياضية', 'حساسات أمامية', 'حساسات خلفية', 'مرايا كهربائية', 'دخول بدون مفتاح', 'أنوار نهارية'],
                'technical_features' => ['تنبيه الاصطدام الامامي', 'قفل الباب تلقائي', 'كاميرا 360°', 'حساس ضغط الاطارات', 'مانع انزلاق', 'رادار', 'مثبت سرعة', 'فرامل ABS'],
                'images' => [
                    'https://images.unsplash.com/photo-1584345604476-8ec5e12e42dd?w=800',
                    'https://images.unsplash.com/photo-1549399542-7e3f8b79c341?w=800'
                ],
                'status' => 'available',
                'is_for_rent' => false,
                'is_auction' => true,
                'allow_similar_ads' => true,
                'advertiser_info' => [
                    'name' => $seller->name,
                    'phone' => $seller->phone,
                    'role' => 'صاحب المزاد'
                ]
            ]
        );

        $auction1 = Auction::updateOrCreate(
            ['vehicle_id' => $v1->id],
            [
                'start_price' => 120000,
                'current_bid' => 135000,
                'step_value' => 2500,
                'deposit_amount' => 5000,
                'starts_at' => Carbon::now()->subHours(2),
                'ends_at' => Carbon::now()->addHours(6),
                'status' => 'live',
                'buyer_commission' => 2.5,
                'seller_commission' => 2.5,
            ]
        );

        // سجل مزايدات للمزاد النشط
        Bid::updateOrCreate(['auction_id' => $auction1->id, 'amount' => 125000], ['user_id' => $bidder2->id, 'created_at' => Carbon::now()->subHour()]);
        Bid::updateOrCreate(['auction_id' => $auction1->id, 'amount' => 130000], ['user_id' => $bidder1->id, 'created_at' => Carbon::now()->subMinutes(30)]);
        Bid::updateOrCreate(['auction_id' => $auction1->id, 'amount' => 135000], ['user_id' => $bidder2->id, 'created_at' => Carbon::now()->subMinutes(5)]);

        // 2. مزاد قادم: بورش 911 كاريرا GTS 2024
        $v2 = Vehicle::updateOrCreate(
            ['ad_title' => 'بورش 911 كاريرا GTS وكالة 2024'],
            [
                'category_id' => $catCars->id,
                'make' => 'بورش',
                'model' => 'بورش 911',
                'year' => 2024,
                'price' => 380000,
                'mileage' => 1200,
                'condition' => 'جديد',
                'body_type' => 'كوبيه',
                'exterior_color' => 'أصفر سباق',
                'interior_color' => 'أسود شامواه',
                'engine_capacity' => '3.0',
                'fuel_type' => 'بنزين',
                'transmission' => 'اوتوماتيك',
                'license_status' => 'جمرك',
                'regional_specs' => 'مواصفات أوروبية',
                'sub_category' => 'مزادات السيارات',
                'main_category' => 'private_cars',
                'country' => 'ليبيا',
                'neighborhood' => 'الهواري، بنغازي',
                'images' => [
                    'https://images.unsplash.com/photo-1614162692292-7ac56d7f7f1e?w=800',
                    'https://images.unsplash.com/photo-1503376780353-7e6692767b70?w=800'
                ],
                'status' => 'available',
                'is_for_rent' => false,
                'is_auction' => true,
                'allow_similar_ads' => true,
                'advertiser_info' => [
                    'name' => 'معرض بنغازي المميز',
                    'phone' => '+218925554433',
                    'role' => 'صاحب المزاد'
                ]
            ]
        );

        Auction::updateOrCreate(
            ['vehicle_id' => $v2->id],
            [
                'start_price' => 320000,
                'current_bid' => 320000,
                'step_value' => 5000,
                'deposit_amount' => 15000,
                'starts_at' => Carbon::now()->addDays(2),
                'ends_at' => Carbon::now()->addDays(4),
                'status' => 'upcoming',
                'buyer_commission' => 2.5,
                'seller_commission' => 2.5,
            ]
        );

        // 3. مزاد منتهي: تيسلا موديل إس بلايد 2023
        $v3 = Vehicle::updateOrCreate(
            ['ad_title' => 'تيسلا موديل إس بلايد كهربائية بالكامل 2023'],
            [
                'category_id' => $catCars->id,
                'make' => 'تيسلا',
                'model' => 'تيسلا موديل إس',
                'year' => 2023,
                'price' => 220000,
                'mileage' => 18000,
                'condition' => 'مستعمل',
                'body_type' => 'سيدان',
                'exterior_color' => 'رمادي ميتاليك',
                'interior_color' => 'أبيض',
                'engine_capacity' => 'كهرباء',
                'fuel_type' => 'كهرباء',
                'transmission' => 'اوتوماتيك',
                'license_status' => 'سارية',
                'regional_specs' => 'مواصفات أمريكية',
                'sub_category' => 'مزادات السيارات',
                'main_category' => 'private_cars',
                'country' => 'ليبيا',
                'neighborhood' => 'حي دمشق، طرابلس',
                'images' => [
                    'https://images.unsplash.com/photo-1536700503339-1e4b06520771?w=800'
                ],
                'status' => 'sold',
                'is_for_rent' => false,
                'is_auction' => true,
                'allow_similar_ads' => false,
            ]
        );

        $auction3 = Auction::updateOrCreate(
            ['vehicle_id' => $v3->id],
            [
                'start_price' => 180000,
                'current_bid' => 215000,
                'step_value' => 2500,
                'deposit_amount' => 8000,
                'starts_at' => Carbon::now()->subDays(3),
                'ends_at' => Carbon::now()->subDay(),
                'status' => 'completed',
                'winner_id' => $bidder1->id,
                'buyer_commission' => 2.5,
                'seller_commission' => 2.5,
            ]
        );

        Bid::updateOrCreate(['auction_id' => $auction3->id, 'amount' => 195000], ['user_id' => $bidder2->id, 'created_at' => Carbon::now()->subDays(2)]);
        Bid::updateOrCreate(['auction_id' => $auction3->id, 'amount' => 215000], ['user_id' => $bidder1->id, 'created_at' => Carbon::now()->subDay()]);

        // 4. سيارات للإيجار: فورد برونكو 2024
        Vehicle::updateOrCreate(
            ['ad_title' => 'فورد برونكو وايلدتراك دفع رباعي للإيجار اليومي والشهري'],
            [
                'category_id' => $catCars->id,
                'make' => 'فورد',
                'model' => 'برونكو',
                'year' => 2024,
                'price' => 450,
                'mileage' => 9000,
                'condition' => 'جديد',
                'body_type' => 'دفع رباعي / SUV',
                'exterior_color' => 'أزرق كحلي',
                'interior_color' => 'أسود وبني',
                'engine_capacity' => '2.7 EcoBoost',
                'fuel_type' => 'بنزين',
                'transmission' => 'اوتوماتيك',
                'license_status' => 'سارية وتأمين شامل',
                'regional_specs' => 'مواصفات خليجية',
                'sub_category' => 'سيارات للإيجار',
                'main_category' => 'private_cars',
                'country' => 'ليبيا',
                'neighborhood' => 'زاوية الدهماني، طرابلس',
                'images' => [
                    'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?w=800'
                ],
                'status' => 'available',
                'is_for_rent' => true,
                'daily_rent_price' => 450,
                'is_auction' => false,
                'allow_similar_ads' => true,
                'advertiser_info' => [
                    'name' => 'شركة الوفاق لتأجير السيارات',
                    'phone' => '+218919988776',
                    'role' => 'معرض تأجير'
                ]
            ]
        );

        // 5. سيارة للإيجار: سكودا أوكتافيا 2024
        Vehicle::updateOrCreate(
            ['ad_title' => 'سكودا أوكتافيا اقتصادية ومريحة للإيجار'],
            [
                'category_id' => $catCars->id,
                'make' => 'سكودا',
                'model' => 'سكودا أوكتافيا',
                'year' => 2024,
                'price' => 220,
                'mileage' => 12000,
                'condition' => 'جديد',
                'body_type' => 'سيدان',
                'exterior_color' => 'فضي ميتاليك',
                'interior_color' => 'بيج',
                'engine_capacity' => '1.4 TSI',
                'fuel_type' => 'بنزين',
                'transmission' => 'اوتوماتيك',
                'license_status' => 'سارية',
                'regional_specs' => 'مواصفات أوروبية',
                'sub_category' => 'سيارات للإيجار',
                'main_category' => 'private_cars',
                'country' => 'ليبيا',
                'neighborhood' => 'طريق المطار، مصراتة',
                'images' => [
                    'https://images.unsplash.com/photo-1541899481282-d53bffe3c35d?w=800'
                ],
                'status' => 'available',
                'is_for_rent' => true,
                'daily_rent_price' => 220,
                'is_auction' => false,
                'allow_similar_ads' => true,
                'advertiser_info' => [
                    'name' => 'معرض مصراتة لتأجير السيارات',
                    'phone' => '+218921122334',
                    'role' => 'معرض تأجير'
                ]
            ]
        );

        // 6. سيارة للبيع: فيراري روما 2023
        Vehicle::updateOrCreate(
            ['ad_title' => 'فيراري روما V8 بحالة الوكالة نظافة تامة'],
            [
                'category_id' => $catCars->id,
                'make' => 'فيراري',
                'model' => 'فيراري روما',
                'year' => 2023,
                'price' => 620000,
                'mileage' => 3200,
                'condition' => 'مستعمل كأنه جديد',
                'body_type' => 'كوبيه رياضية',
                'exterior_color' => 'كاربون رمادي',
                'interior_color' => 'أحمر فاخر',
                'engine_capacity' => '3.9 Twin Turbo',
                'fuel_type' => 'بنزين',
                'transmission' => 'اوتوماتيك F1',
                'license_status' => 'سارية',
                'regional_specs' => 'مواصفات خليجية',
                'sub_category' => 'سيارات للبيع',
                'main_category' => 'private_cars',
                'country' => 'ليبيا',
                'neighborhood' => 'حي الأندلس، طرابلس',
                'images' => [
                    'https://images.unsplash.com/photo-1592198084033-aade902d1aae?w=800'
                ],
                'status' => 'available',
                'is_for_rent' => false,
                'is_auction' => false,
                'allow_similar_ads' => true,
                'advertiser_info' => [
                    'name' => 'معرض الصقور للسيارات الفارهة',
                    'phone' => '+218917766554',
                    'role' => 'معرض معتمد'
                ]
            ]
        );

        // 7. سيارة للبيع: لامبرجيني أوروس 2024
        Vehicle::updateOrCreate(
            ['ad_title' => 'لامبرجيني أوروس بيرفورمانتي V8 موديل 2024'],
            [
                'category_id' => $catCars->id,
                'make' => 'لامبرجيني',
                'model' => 'لامبرجيني أوروس',
                'year' => 2024,
                'price' => 890000,
                'mileage' => 1500,
                'condition' => 'جديد',
                'body_type' => 'دفع رباعي / SUV',
                'exterior_color' => 'برتقالي Arancio Borealis',
                'interior_color' => 'أسود مع تطريز برتقالي',
                'engine_capacity' => '4.0 V8 Bi-Turbo',
                'fuel_type' => 'بنزين',
                'transmission' => 'اوتوماتيك',
                'license_status' => 'سارية',
                'regional_specs' => 'مواصفات خليجية',
                'sub_category' => 'سيارات للبيع',
                'main_category' => 'private_cars',
                'country' => 'ليبيا',
                'neighborhood' => 'النوفليين، طرابلس',
                'images' => [
                    'https://images.unsplash.com/photo-1544829099-b9a0c07fad1a?w=800'
                ],
                'status' => 'available',
                'is_for_rent' => false,
                'is_auction' => false,
                'allow_similar_ads' => true,
                'advertiser_info' => [
                    'name' => 'معرض النخبة الملكية',
                    'phone' => '+218913344556',
                    'role' => 'معرض معتمد'
                ]
            ]
        );
    }
}
