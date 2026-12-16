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
        Schema::table('auctions', function (Blueprint $table) {
            $table->decimal('step_value', 15, 2)->default(0)->after('current_bid');
            $table->decimal('deposit_amount', 15, 2)->default(0)->after('step_value');
            $table->foreignId('winner_id')->nullable()->constrained('users')->nullOnDelete()->after('status');
            $table->decimal('buyer_commission', 5, 2)->default(0)->after('winner_id');
            $table->decimal('seller_commission', 5, 2)->default(0)->after('buyer_commission');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('auctions', function (Blueprint $table) {
            $table->dropForeign(['winner_id']);
            $table->dropColumn(['step_value', 'deposit_amount', 'winner_id', 'buyer_commission', 'seller_commission']);
        });
    }
};
