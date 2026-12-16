<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('user_device_tokens')) {
            Schema::create('user_device_tokens', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained()->cascadeOnDelete();
                $table->string('fcm_token', 512)->unique();
                $table->string('platform', 20)->default('android');
                $table->timestamps();
                $table->index('user_id');
            });
        }

        if (! Schema::hasTable('reports')) {
            Schema::create('reports', function (Blueprint $table) {
                $table->id();
                $table->foreignId('reporter_id')->constrained('users')->cascadeOnDelete();
                $table->foreignId('reported_user_id')->nullable()->constrained('users')->nullOnDelete();
                $table->foreignId('vehicle_id')->nullable()->constrained('vehicles')->nullOnDelete();
                $table->foreignId('auction_id')->nullable()->constrained('auctions')->nullOnDelete();
                $table->string('reason', 150);
                $table->text('details')->nullable();
                $table->string('status', 30)->default('pending'); // pending, reviewed, dismissed
                $table->timestamps();
                $table->index(['status', 'created_at']);
            });
        }

        if (! Schema::hasTable('blocked_users')) {
            Schema::create('blocked_users', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
                $table->foreignId('blocked_user_id')->constrained('users')->cascadeOnDelete();
                $table->timestamps();
                $table->unique(['user_id', 'blocked_user_id']);
            });
        }

        if (! Schema::hasTable('wallet_deposit_requests')) {
            Schema::create('wallet_deposit_requests', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained()->cascadeOnDelete();
                $table->decimal('amount', 15, 2);
                $table->string('payment_method', 100)->default('حوالة مصرفية');
                $table->string('reference_number', 150)->nullable();
                $table->text('notes')->nullable();
                $table->string('status', 30)->default('pending'); // pending, approved, rejected
                $table->foreignId('reviewed_by')->nullable()->constrained('users')->nullOnDelete();
                $table->timestamps();
                $table->index(['status', 'created_at']);
            });
        }

        if (Schema::hasTable('vehicles') && ! Schema::hasColumn('vehicles', 'rejection_reason')) {
            Schema::table('vehicles', function (Blueprint $table) {
                $table->text('rejection_reason')->nullable()->after('status');
            });
        }

        if (Schema::hasTable('auctions') && ! Schema::hasColumn('auctions', 'rejection_reason')) {
            Schema::table('auctions', function (Blueprint $table) {
                $table->text('rejection_reason')->nullable()->after('status');
            });
        }

        if (Schema::hasTable('users') && ! Schema::hasColumn('users', 'apple_id')) {
            Schema::table('users', function (Blueprint $table) {
                $table->string('apple_id')->nullable()->unique()->after('google_id');
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('wallet_deposit_requests');
        Schema::dropIfExists('blocked_users');
        Schema::dropIfExists('reports');
        Schema::dropIfExists('user_device_tokens');
    }
};
