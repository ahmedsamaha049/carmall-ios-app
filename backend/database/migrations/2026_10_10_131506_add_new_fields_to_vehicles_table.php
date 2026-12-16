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
        Schema::table('vehicles', function (Blueprint $table) {
            $table->string('main_category')->nullable()->comment('private_cars, trucks, heavy_equipment');
            $table->string('ad_title')->nullable();
            $table->string('country')->nullable();
            $table->string('neighborhood')->nullable();
            $table->json('advertiser_info')->nullable();
            $table->boolean('allow_similar_ads')->default(true);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('vehicles', function (Blueprint $table) {
            $table->dropColumn([
                'main_category',
                'ad_title',
                'country',
                'neighborhood',
                'advertiser_info',
                'allow_similar_ads'
            ]);
        });
    }
};
