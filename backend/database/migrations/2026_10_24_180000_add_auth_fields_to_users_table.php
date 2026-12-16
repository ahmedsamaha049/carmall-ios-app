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
        Schema::table('users', function (Blueprint $table) {
            $table->string('phone')->nullable()->unique()->after('email');
            $table->string('account_type')->default('user')->after('phone'); // user, showroom, admin
            $table->string('avatar')->nullable()->after('account_type');
            $table->string('google_id')->nullable()->after('avatar');
            $table->boolean('two_factor_enabled')->default(false)->after('google_id');
            $table->string('two_factor_code')->nullable()->after('two_factor_enabled');
            $table->boolean('is_active')->default(true)->after('two_factor_code');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn([
                'phone',
                'account_type',
                'avatar',
                'google_id',
                'two_factor_enabled',
                'two_factor_code',
                'is_active',
            ]);
        });
    }
};
