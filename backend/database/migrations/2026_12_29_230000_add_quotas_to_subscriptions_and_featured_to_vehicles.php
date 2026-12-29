<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('subscription_plans', function (Blueprint $table) {
            if (! Schema::hasColumn('subscription_plans', 'max_ads')) {
                $table->integer('max_ads')->default(5)->after('duration_days');
            }
            if (! Schema::hasColumn('subscription_plans', 'max_auctions')) {
                $table->integer('max_auctions')->default(0)->after('max_ads');
            }
            if (! Schema::hasColumn('subscription_plans', 'max_featured_ads')) {
                $table->integer('max_featured_ads')->default(0)->after('max_auctions');
            }
            if (! Schema::hasColumn('subscription_plans', 'grants_verified_badge')) {
                $table->boolean('grants_verified_badge')->default(false)->after('max_featured_ads');
            }
        });

        // تعبئة الحدود الرقمية الواقعية للباقات الحالية تلقائياً
        DB::table('subscription_plans')->where('slug', 'individual_silver')->update([
            'max_ads' => 5,
            'max_auctions' => 0,
            'max_featured_ads' => 1,
            'grants_verified_badge' => false,
        ]);
        DB::table('subscription_plans')->where('slug', 'individual_gold')->update([
            'max_ads' => 20,
            'max_auctions' => 1,
            'max_featured_ads' => 4,
            'grants_verified_badge' => true,
        ]);
        DB::table('subscription_plans')->where('slug', 'individual_super_gold')->update([
            'max_ads' => -1,
            'max_auctions' => 4,
            'max_featured_ads' => 10,
            'grants_verified_badge' => true,
        ]);
        DB::table('subscription_plans')->where('slug', 'showroom_super_gold')->update([
            'max_ads' => -1,
            'max_auctions' => -1,
            'max_featured_ads' => -1,
            'grants_verified_badge' => true,
        ]);

        Schema::table('subscriptions', function (Blueprint $table) {
            if (! Schema::hasColumn('subscriptions', 'user_id')) {
                $table->foreignId('user_id')->nullable()->after('id')->constrained('users')->nullOnDelete();
            }
            if (! Schema::hasColumn('subscriptions', 'subscription_plan_id')) {
                $table->foreignId('subscription_plan_id')->nullable()->after('showroom_id')->constrained('subscription_plans')->nullOnDelete();
            }
            if (Schema::hasColumn('subscriptions', 'showroom_id')) {
                $table->unsignedBigInteger('showroom_id')->nullable()->change();
            }
        });

        Schema::table('vehicles', function (Blueprint $table) {
            if (! Schema::hasColumn('vehicles', 'is_featured')) {
                $table->boolean('is_featured')->default(false)->after('status')->index();
            }
        });
    }

    public function down(): void
    {
        Schema::table('subscription_plans', function (Blueprint $table) {
            $cols = [];
            foreach (['max_ads', 'max_auctions', 'max_featured_ads', 'grants_verified_badge'] as $c) {
                if (Schema::hasColumn('subscription_plans', $c)) {
                    $cols[] = $c;
                }
            }
            if ($cols) {
                $table->dropColumn($cols);
            }
        });

        Schema::table('subscriptions', function (Blueprint $table) {
            if (Schema::hasColumn('subscriptions', 'subscription_plan_id')) {
                $table->dropConstrainedForeignId('subscription_plan_id');
            }
            if (Schema::hasColumn('subscriptions', 'user_id')) {
                $table->dropConstrainedForeignId('user_id');
            }
        });

        Schema::table('vehicles', function (Blueprint $table) {
            if (Schema::hasColumn('vehicles', 'is_featured')) {
                $table->dropColumn('is_featured');
            }
        });
    }
};
