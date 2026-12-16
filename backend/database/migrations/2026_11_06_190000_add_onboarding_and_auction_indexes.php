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
        // 1. إضافة حقل حالة إكمال التسجيل (Onboarding) للمستخدمين
        if (!Schema::hasColumn('users', 'is_onboarded')) {
            Schema::table('users', function (Blueprint $table) {
                $table->boolean('is_onboarded')->default(false)->after('two_factor_code');
            });
        }

        // 2. تحسين فهارس المزايدات والمزادات لسرعة فائقة واستيعاب ملايين السجلات
        Schema::table('bids', function (Blueprint $table) {
            try {
                $table->index(['auction_id', 'amount'], 'bids_auction_id_amount_index');
            } catch (\Throwable $e) {}
            try {
                $table->index(['auction_id', 'created_at'], 'bids_auction_id_created_at_index');
            } catch (\Throwable $e) {}
        });

        Schema::table('auctions', function (Blueprint $table) {
            try {
                $table->index(['status', 'ends_at'], 'auctions_status_ends_at_index');
            } catch (\Throwable $e) {}
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        if (Schema::hasColumn('users', 'is_onboarded')) {
            Schema::table('users', function (Blueprint $table) {
                $table->dropColumn('is_onboarded');
            });
        }

        Schema::table('bids', function (Blueprint $table) {
            try {
                $table->dropIndex('bids_auction_id_amount_index');
            } catch (\Throwable $e) {}
            try {
                $table->dropIndex('bids_auction_id_created_at_index');
            } catch (\Throwable $e) {}
        });

        Schema::table('auctions', function (Blueprint $table) {
            try {
                $table->dropIndex('auctions_status_ends_at_index');
            } catch (\Throwable $e) {}
        });
    }
};
