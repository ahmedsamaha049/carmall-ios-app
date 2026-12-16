<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\SubscriptionPlan;

class SubscriptionPlanSeeder extends Seeder
{
    public function run(): void
    {
        // 1. Individual: Silver Plan (باقة فضية)
        SubscriptionPlan::updateOrCreate(
            ['slug' => 'individual_silver'],
            [
                'name_ar' => 'الباقة الفضية',
                'name_en' => 'Silver Plan',
                'account_type' => 'individual',
                'price' => 50.00,
                'original_price' => 75.00,
                'duration_days' => 30,
                'features' => [
                    'إضافة حتى 5 إعلانات سيارات شهرياً',
                    'إعلان واحد مميز يظهر في مقدمة البحث',
                    'ظهور مباشر في قسم السيارات المتاحة',
                    'دعم فني سريع عبر الواتساب',
                ],
                'badge_text' => 'اقتصادية ومناسبة',
                'icon_name' => 'shield', // Professional vector shield
                'color_hex' => '#94A3B8',
                'is_active' => true,
                'is_featured' => false,
                'sort_order' => 1,
            ]
        );

        // 2. Individual: Gold Plan (باقة ذهبية)
        SubscriptionPlan::updateOrCreate(
            ['slug' => 'individual_gold'],
            [
                'name_ar' => 'الباقة الذهبية',
                'name_en' => 'Gold Plan',
                'account_type' => 'individual',
                'price' => 120.00,
                'original_price' => 160.00,
                'duration_days' => 30,
                'features' => [
                    'إضافة حتى 20 إعلان سيارة شهرياً',
                    '4 إعلانات مميزة مثبتة في الأعلى',
                    'إمكانية إنشاء مزاد مباشر واحد شهرياً',
                    'شارة مستخدم موثق مميز على الحساب',
                    'إحصائيات تفصيلية لعدد المشاهدات والاتصالات',
                ],
                'badge_text' => 'الأكثر مبيعاً',
                'icon_name' => 'star', // Professional vector star
                'color_hex' => '#FFB800',
                'is_active' => true,
                'is_featured' => true,
                'sort_order' => 2,
            ]
        );

        // 3. Individual: Super Gold Plan (باقة سوبر ذهب للأفراد)
        SubscriptionPlan::updateOrCreate(
            ['slug' => 'individual_super_gold'],
            [
                'name_ar' => 'باقة سوبر ذهب',
                'name_en' => 'Super Gold Plan',
                'account_type' => 'individual',
                'price' => 220.00,
                'original_price' => 300.00,
                'duration_days' => 30,
                'features' => [
                    'إعلانات غير محدودة طوال فترة الاشتراك',
                    '10 إعلانات مميزة تظهر بشريط VIP الذهبي',
                    'إمكانية إنشاء حتى 4 مزادات مباشرة شهرياً',
                    'أولوية ظهور العروض في الصفحة الرئيسية',
                    'شارة سوبر ذهب الحصرية للمستخدمين المتميزين',
                    'مدير دعم فني شخصي متاح 24/7',
                ],
                'badge_text' => 'أعلى باقة للأفراد',
                'icon_name' => 'diamond', // Professional vector diamond
                'color_hex' => '#FF6B00',
                'is_active' => true,
                'is_featured' => true,
                'sort_order' => 3,
            ]
        );

        // 4. Showroom / Dealer: Single SUPER GOLD Package (باقة سوبر ذهب للمعارض والشركات)
        SubscriptionPlan::updateOrCreate(
            ['slug' => 'showroom_super_gold'],
            [
                'name_ar' => 'باقة سوبر ذهب (VIP المعارض والشركات)',
                'name_en' => 'Super Gold Showroom VIP',
                'account_type' => 'showroom',
                'price' => 450.00,
                'original_price' => 600.00,
                'duration_days' => 30,
                'features' => [
                    'إضافة إعلانات سيارات غير محدودة لمعرضك',
                    'جميع الإعلانات مميزة ومثبتة تلقائياً في صدارة البحث',
                    'إدارة حتى 5 فروع وحسابات للموظفين وممثلي المبيعات',
                    'صلاحية تنظيم مزادات حية غير محدودة مع لوحة تحكم فورية',
                    'لوحة تحكم إدارية كاملة (Filament Admin) لإدارة المخزون والمبيعات',
                    'صفحة معرض رسمية موثقة برابط خاص وشعار معتمد',
                    'تنبيهات فورية عند إضافة أي مشتري لطلب سيارة في مدينتك',
                    'مدير حساب تنفيذي ودعم VIP على مدار الساعة',
                ],
                'badge_text' => 'الحل الشامل للمعارض والوكلاء',
                'icon_name' => 'storefront', // Professional vector storefront
                'color_hex' => '#FFD700',
                'is_active' => true,
                'is_featured' => true,
                'sort_order' => 1,
            ]
        );
    }
}
