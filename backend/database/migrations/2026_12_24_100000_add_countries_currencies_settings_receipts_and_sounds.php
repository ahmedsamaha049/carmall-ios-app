<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // 1. جدول الدول (Item 6)
        if (! Schema::hasTable('countries')) {
            Schema::create('countries', function (Blueprint $table) {
                $table->id();
                $table->string('name_ar');
                $table->string('name_en')->nullable();
                $table->string('code', 10)->unique();
                $table->string('flag', 20)->nullable();
                $table->string('currency_code', 10)->default('LYD');
                $table->string('currency_symbol', 15)->default('د.ل');
                $table->string('dial_code', 15)->nullable();
                $table->boolean('is_active')->default(true);
                $table->unsignedInteger('sort_order')->default(0);
                $table->timestamps();
            });
        }

        // ربط المدن بالدولة
        if (Schema::hasTable('cities') && ! Schema::hasColumn('cities', 'country_id')) {
            Schema::table('cities', function (Blueprint $table) {
                $table->foreignId('country_id')->nullable()->after('id')->constrained('countries')->nullOnDelete();
            });
        }

        // زراعة الدولة الافتراضية (ليبيا) وربط جميع المدن الحالية بها
        $libyaId = DB::table('countries')->where('code', 'LY')->value('id');
        if (! $libyaId) {
            $libyaId = DB::table('countries')->insertGetId([
                'name_ar' => 'ليبيا',
                'name_en' => 'Libya',
                'code' => 'LY',
                'flag' => '🇱🇾',
                'currency_code' => 'LYD',
                'currency_symbol' => 'د.ل',
                'dial_code' => '+218',
                'is_active' => true,
                'sort_order' => 1,
                'created_at' => now(),
                'updated_at' => now(),
            ]);
        }

        if (Schema::hasTable('cities') && Schema::hasColumn('cities', 'country_id')) {
            DB::table('cities')->whereNull('country_id')->update(['country_id' => $libyaId]);
        }

        // 2. إضافة العملة للمركبات والمزادات (Item 5)
        if (Schema::hasTable('vehicles') && ! Schema::hasColumn('vehicles', 'currency')) {
            Schema::table('vehicles', function (Blueprint $table) {
                $table->string('currency', 10)->default('LYD')->after('price');
            });
        }
        if (Schema::hasTable('auctions') && ! Schema::hasColumn('auctions', 'currency')) {
            Schema::table('auctions', function (Blueprint $table) {
                $table->string('currency', 10)->default('LYD')->after('start_price');
            });
        }

        // 3. إضافة صورة الإيصال لطلبات شحن المحفظة (Item 15)
        if (Schema::hasTable('wallet_deposit_requests') && ! Schema::hasColumn('wallet_deposit_requests', 'receipt_image')) {
            Schema::table('wallet_deposit_requests', function (Blueprint $table) {
                $table->string('receipt_image', 512)->nullable()->after('reference_number');
            });
        }

        // 4. تفضيل نغمة الإشعارات للمستخدم (Item 13)
        if (Schema::hasTable('users') && ! Schema::hasColumn('users', 'notification_sound')) {
            Schema::table('users', function (Blueprint $table) {
                $table->string('notification_sound', 80)->default('notification_chime')->after('two_factor_enabled');
            });
        }

        // 5. جدول إعدادات المنصة الديناميكية (رقم الدعم، مصرف الوحدة، روابط المتجر، توقيت المزاد) (Items 10, 15, 16, 17)
        if (! Schema::hasTable('app_settings')) {
            Schema::create('app_settings', function (Blueprint $table) {
                $table->id();
                $table->string('key')->unique();
                $table->text('value')->nullable();
                $table->string('label')->nullable();
                $table->string('group')->default('general');
                $table->timestamps();
            });
        }

        $defaults = [
            ['key' => 'support_phone', 'value' => '+218 91-4126646', 'label' => 'رقم هاتف الدعم الفني', 'group' => 'support'],
            ['key' => 'support_whatsapp', 'value' => '+218914126646', 'label' => 'رقم واتساب الدعم الفني', 'group' => 'support'],
            ['key' => 'bank_name', 'value' => 'مصرف الوحدة', 'label' => 'اسم المصرف لاستلام التحويلات', 'group' => 'payment'],
            ['key' => 'bank_account_number', 'value' => '106005329590011', 'label' => 'رقم حساب مصرف الوحدة', 'group' => 'payment'],
            ['key' => 'bank_iban', 'value' => 'LY37005106106005329590011', 'label' => 'رقم الآيبان (IBAN)', 'group' => 'payment'],
            ['key' => 'auction_sniping_seconds', 'value' => '120', 'label' => 'مدة التمديد التلقائي بعد آخر مزايدة (بالثواني)', 'group' => 'auction'],
            ['key' => 'android_store_url', 'value' => 'https://play.google.com/store/apps/details?id=com.samaha.carmall', 'label' => 'رابط التطبيق على Google Play', 'group' => 'links'],
            ['key' => 'ios_store_url', 'value' => 'https://apps.apple.com/search?term=CarMall', 'label' => 'رابط التطبيق على App Store', 'group' => 'links'],
        ];

        foreach ($defaults as $row) {
            DB::table('app_settings')->updateOrInsert(
                ['key' => $row['key']],
                array_merge($row, ['created_at' => now(), 'updated_at' => now()])
            );
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('cities') && Schema::hasColumn('cities', 'country_id')) {
            Schema::table('cities', function (Blueprint $table) {
                $table->dropConstrainedForeignId('country_id');
            });
        }
        Schema::dropIfExists('countries');
        Schema::dropIfExists('app_settings');

        if (Schema::hasTable('vehicles') && Schema::hasColumn('vehicles', 'currency')) {
            Schema::table('vehicles', function (Blueprint $table) {
                $table->dropColumn('currency');
            });
        }
        if (Schema::hasTable('auctions') && Schema::hasColumn('auctions', 'currency')) {
            Schema::table('auctions', function (Blueprint $table) {
                $table->dropColumn('currency');
            });
        }
        if (Schema::hasTable('wallet_deposit_requests') && Schema::hasColumn('wallet_deposit_requests', 'receipt_image')) {
            Schema::table('wallet_deposit_requests', function (Blueprint $table) {
                $table->dropColumn('receipt_image');
            });
        }
        if (Schema::hasTable('users') && Schema::hasColumn('users', 'notification_sound')) {
            Schema::table('users', function (Blueprint $table) {
                $table->dropColumn('notification_sound');
            });
        }
    }
};
