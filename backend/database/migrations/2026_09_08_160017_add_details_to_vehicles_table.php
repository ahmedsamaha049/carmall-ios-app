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
            $table->string('body_type')->nullable();
            $table->string('exterior_color')->nullable();
            $table->string('interior_color')->nullable();
            $table->string('engine_capacity')->nullable();
            $table->string('fuel_type')->nullable();
            $table->string('transmission')->nullable();
            $table->string('license_status')->nullable();
            $table->string('regional_specs')->nullable();
            $table->string('sub_category')->nullable();
            $table->json('internal_features')->nullable();
            $table->json('external_features')->nullable();
            $table->json('technical_features')->nullable();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('vehicles', function (Blueprint $table) {
            $table->dropColumn([
                'body_type', 'exterior_color', 'interior_color', 'engine_capacity', 
                'fuel_type', 'transmission', 'license_status', 'regional_specs', 
                'sub_category', 'internal_features', 'external_features', 'technical_features'
            ]);
        });
    }
};
