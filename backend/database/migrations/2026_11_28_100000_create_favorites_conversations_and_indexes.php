<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // 1. جدول المفضلة الحقيقي مربوط بالمستخدم والمركبة
        if (! Schema::hasTable('favorites')) {
            Schema::create('favorites', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained()->cascadeOnDelete();
                $table->foreignId('vehicle_id')->constrained()->cascadeOnDelete();
                $table->timestamps();
                $table->unique(['user_id', 'vehicle_id']);
            });
        }

        // 2. جدول المحادثات المباشرة والرسائل بين المشتري والبائع
        if (! Schema::hasTable('conversations')) {
            Schema::create('conversations', function (Blueprint $table) {
                $table->id();
                $table->foreignId('buyer_id')->constrained('users')->cascadeOnDelete();
                $table->foreignId('seller_id')->constrained('users')->cascadeOnDelete();
                $table->foreignId('vehicle_id')->nullable()->constrained('vehicles')->nullOnDelete();
                $table->timestamp('last_message_at')->nullable();
                $table->timestamps();
                $table->unique(['buyer_id', 'seller_id', 'vehicle_id']);
            });
        }

        if (! Schema::hasTable('messages')) {
            Schema::create('messages', function (Blueprint $table) {
                $table->id();
                $table->foreignId('conversation_id')->constrained('conversations')->cascadeOnDelete();
                $table->foreignId('sender_id')->constrained('users')->cascadeOnDelete();
                $table->text('body');
                $table->boolean('is_read')->default(false);
                $table->timestamps();
                $table->index(['conversation_id', 'created_at']);
            });
        }

        // 3. تحسين فهارس الإشعارات، المحافظ، الإيجارات، والمركبات
        if (Schema::hasTable('app_notifications')) {
            Schema::table('app_notifications', function (Blueprint $table) {
                $table->index(['user_id', 'is_read', 'created_at'], 'idx_notif_user_read_time');
            });
        }

        if (Schema::hasTable('wallet_transactions')) {
            Schema::table('wallet_transactions', function (Blueprint $table) {
                $table->index(['wallet_id', 'reference_id', 'type'], 'idx_wtx_wallet_ref_type');
            });
        }

        if (Schema::hasTable('rentals')) {
            Schema::table('rentals', function (Blueprint $table) {
                $table->index(['vehicle_id', 'status', 'start_date', 'end_date'], 'idx_rentals_avail');
            });
        }

        if (Schema::hasTable('vehicles')) {
            Schema::table('vehicles', function (Blueprint $table) {
                $table->index(['is_for_rent', 'status', 'daily_rent_price'], 'idx_veh_rent_status');
            });
        }

        // 4. إزالة الفهارس المكررة على bids و auctions لتحسين سرعة الكتابة أثناء المزاد
        if (DB::getDriverName() === 'mysql') {
            $dropIfExists = function (string $table, string $index) {
                $exists = DB::select("SHOW INDEX FROM `{$table}` WHERE Key_name = ?", [$index]);
                if (! empty($exists)) {
                    DB::statement("ALTER TABLE `{$table}` DROP INDEX `{$index}`");
                }
            };
            $dropIfExists('bids', 'bids_auction_id_amount_index');
            $dropIfExists('bids', 'bids_auction_id_created_at_index');
            $dropIfExists('auctions', 'auctions_status_ends_at_index');
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('messages');
        Schema::dropIfExists('conversations');
        Schema::dropIfExists('favorites');
    }
};
