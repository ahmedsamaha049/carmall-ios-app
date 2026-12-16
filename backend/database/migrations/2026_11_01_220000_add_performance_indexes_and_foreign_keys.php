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
        // 1. Performance Indexes for Auctions
        Schema::table('auctions', function (Blueprint $table) {
            if (!Schema::hasColumn('auctions', 'seller_id')) {
                $table->foreignId('seller_id')->nullable()->after('vehicle_id')->constrained('users')->nullOnDelete();
            }
            $table->index(['status', 'ends_at'], 'idx_auctions_status_ends');
        });

        // 2. High-Concurrency Indexes for Bids
        Schema::table('bids', function (Blueprint $table) {
            $table->index(['auction_id', 'amount'], 'idx_bids_auction_amount');
            $table->index(['auction_id', 'created_at'], 'idx_bids_auction_time');
        });

        // 3. Fast Filtering Indexes for Vehicles
        Schema::table('vehicles', function (Blueprint $table) {
            if (!Schema::hasColumn('vehicles', 'user_id')) {
                $table->foreignId('user_id')->nullable()->after('id')->constrained('users')->nullOnDelete();
            }
            $table->index(['status', 'is_auction', 'is_for_rent'], 'idx_vehicles_status_types');
            $table->index(['make', 'year'], 'idx_vehicles_make_year');
            $table->index(['price'], 'idx_vehicles_price');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('auctions', function (Blueprint $table) {
            $table->dropIndex('idx_auctions_status_ends');
            if (Schema::hasColumn('auctions', 'seller_id')) {
                $table->dropForeign(['seller_id']);
                $table->dropColumn('seller_id');
            }
        });

        Schema::table('bids', function (Blueprint $table) {
            $table->dropIndex('idx_bids_auction_amount');
            $table->dropIndex('idx_bids_auction_time');
        });

        Schema::table('vehicles', function (Blueprint $table) {
            $table->dropIndex('idx_vehicles_status_types');
            $table->dropIndex('idx_vehicles_make_year');
            $table->dropIndex('idx_vehicles_price');
            if (Schema::hasColumn('vehicles', 'user_id')) {
                $table->dropForeign(['user_id']);
                $table->dropColumn('user_id');
            }
        });
    }
};

