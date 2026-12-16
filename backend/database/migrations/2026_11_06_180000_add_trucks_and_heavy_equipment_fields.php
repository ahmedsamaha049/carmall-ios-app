<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('brands', function (Blueprint $table) {
            if (!Schema::hasColumn('brands', 'category_type')) {
                $table->string('category_type')->default('cars')->after('sort_order')->index()
                      ->comment('cars, trucks, heavy_equipment, multi');
            }
        });

        Schema::table('vehicle_models', function (Blueprint $table) {
            if (!Schema::hasColumn('vehicle_models', 'equipment_type')) {
                $table->string('equipment_type')->nullable()->after('name')->index()
                      ->comment('نوع المعدة مثل: اسطوانات الدمك، الحفارات، رافعة برجية...');
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('brands', function (Blueprint $table) {
            if (Schema::hasColumn('brands', 'category_type')) {
                $table->dropColumn('category_type');
            }
        });

        Schema::table('vehicle_models', function (Blueprint $table) {
            if (Schema::hasColumn('vehicle_models', 'equipment_type')) {
                $table->dropColumn('equipment_type');
            }
        });
    }
};

