<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\CarRequest;
use App\Models\CarOffer;
use App\Models\CarOfferMessage;
use App\Models\User;

class CarRequestSeeder extends Seeder
{
    public function run(): void
    {
        $user = User::first();
        $userId = $user ? $user->id : null;

        $r1 = CarRequest::create([
            'user_id' => $userId,
            'user_name' => 'طارق الزنتاني',
            'user_phone' => '0912233445',
            'make' => 'تويوتا',
            'model' => 'لاند كروزر VXR',
            'year_min' => 2022,
            'year_max' => 2024,
            'budget' => 380000.00,
            'city' => 'طرابلس',
            'transmission' => 'أوتوماتيك',
            'fuel_type' => 'بنزين',
            'notes' => 'مطلوب تويوتا لاند كروزر VXR بحالة الوكالة، خالية من الصدم والرش، يفضل اللون أبيض لؤلؤي والداخلية جملي.',
            'status' => 'active',
        ]);

        $r2 = CarRequest::create([
            'user_id' => $userId,
            'user_name' => 'محمد الفيتوري',
            'user_phone' => '0925566778',
            'make' => 'مرسيدس-بنز',
            'model' => 'E300 AMG',
            'year_min' => 2021,
            'year_max' => 2023,
            'budget' => 220000.00,
            'city' => 'بنغازي',
            'transmission' => 'أوتوماتيك',
            'fuel_type' => 'بنزين',
            'notes' => 'مطلوب مرسيدس E300 كاملة المواصفات AMG Kit، سقف بانوراما وكاميرات 360.',
            'status' => 'active',
        ]);

        $r3 = CarRequest::create([
            'user_id' => $userId,
            'user_name' => 'سالم الورفلي',
            'user_phone' => '0919988776',
            'make' => 'هيونداي',
            'model' => 'سنتافي',
            'year_min' => 2020,
            'year_max' => 2022,
            'budget' => 95000.00,
            'city' => 'مصراتة',
            'transmission' => 'أوتوماتيك',
            'fuel_type' => 'بنزين',
            'notes' => 'مطلوب سنتافي دفع رباعي 7 ركاب بحالة ممتازة للمعاينة الفورية نقداً.',
            'status' => 'active',
        ]);

        // Create sample offer on Request 1
        $offer1 = CarOffer::create([
            'car_request_id' => $r1->id,
            'user_id' => $userId,
            'user_name' => 'معرض السرايا للسيارات الفاخرة',
            'user_phone' => '0917788990',
            'price' => 375000.00,
            'year' => 2023,
            'mileage' => '12,000 كم',
            'description' => 'متوفر لدينا لاند كروزر VXR 2023 وكالة تويوتا، لون أبيض لؤلؤي، ممشى حقيقي 12 ألف، حماية كاملة وفحص معتمد 100%. جاهزة للتسليم فوراً.',
            'images' => [
                'https://images.unsplash.com/photo-1549399542-7e3f8b79c341?w=800',
                'https://images.unsplash.com/photo-1503376780353-7e6692767b70?w=800',
            ],
            'status' => 'pending',
        ]);

        CarOfferMessage::create([
            'car_offer_id' => $offer1->id,
            'sender_id' => null,
            'sender_name' => 'معرض السرايا للسيارات الفاخرة',
            'message' => 'السلام عليكم أخي طارق، السيارة متوفرة بصالة العرض في طريق الشط وجاهزة للفحص في أي وقت.',
            'is_from_requester' => false,
        ]);

        CarOfferMessage::create([
            'car_offer_id' => $offer1->id,
            'sender_id' => $userId,
            'sender_name' => 'طارق الزنتاني',
            'message' => 'وعليكم السلام، ممتاز جداً. هل السعر قابل للتفاوض البسيط عند الجدية؟',
            'is_from_requester' => true,
        ]);
    }
}
