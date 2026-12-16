<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // 1. Composite & Search Indexes for Vehicles (High Scale Queries)
        Schema::table('vehicles', function (Blueprint $table) {
            // مؤشر مركب حاسم: فلترة بالمدينة والحالة مع الترتيب الزمني
            $table->index(['city', 'status', 'created_at'], 'idx_veh_city_status_date');
            
            // مؤشر مركب للماركة والموديل والحالة
            $table->index(['make', 'model', 'status'], 'idx_veh_make_model_status');

            // مؤشر البحث النصي FullText (إذا كان مشغل قاعدة البيانات يدعمه مثل MySQL / MariaDB / PostgreSQL)
            $driver = DB::getDriverName();
            if (in_array($driver, ['mysql', 'mariadb', 'pgsql'])) {
                try {
                    $table->fullText(['ad_title', 'make', 'model'], 'idx_veh_fulltext');
                } catch (\Throwable $e) {
                    // Fallback if fulltext is already present or unsupported by specific table engine
                }
            }
        });

        // 2. Composite Timeline Index for Auctions
        Schema::table('auctions', function (Blueprint $table) {
            $table->index(['status', 'starts_at', 'ends_at'], 'idx_auctions_timeline');
        });

        // 3. Composite Indexes for Car Requests
        if (Schema::hasTable('car_requests')) {
            Schema::table('car_requests', function (Blueprint $table) {
                $table->index(['city', 'created_at'], 'idx_requests_city_date');
                $table->index(['make', 'model'], 'idx_requests_make_model');
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('vehicles', function (Blueprint $table) {
            $table->dropIndex('idx_veh_city_status_date');
            $table->dropIndex('idx_veh_make_model_status');

            $driver = DB::getDriverName();
            if (in_array($driver, ['mysql', 'mariadb', 'pgsql'])) {
                try {
                    $table->dropIndex('idx_veh_fulltext');
                } catch (\Throwable $e) {}
            }
        });

        Schema::table('auctions', function (Blueprint $table) {
            $table->dropIndex('idx_auctions_timeline');
        });

        if (Schema::hasTable('car_requests')) {
            Schema::table('car_requests', function (Blueprint $table) {
                $table->dropIndex('idx_requests_city_date');
                $table->dropIndex('idx_requests_make_model');
            });
        }
    }
};

