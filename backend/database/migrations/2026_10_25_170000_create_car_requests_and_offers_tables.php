<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('car_requests', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('user_name')->default('مشتري كود');
            $table->string('user_phone')->nullable();
            $table->string('make');
            $table->string('model');
            $table->integer('year_min')->nullable();
            $table->integer('year_max')->nullable();
            $table->decimal('budget', 12, 2);
            $table->string('city')->default('طرابلس');
            $table->string('transmission')->nullable();
            $table->string('fuel_type')->nullable();
            $table->text('notes')->nullable();
            $table->string('status')->default('active'); // active, closed, fulfilled
            $table->timestamps();
        });

        Schema::create('car_offers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('car_request_id')->constrained('car_requests')->cascadeOnDelete();
            $table->foreignId('user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('user_name')->default('بائع');
            $table->string('user_phone')->nullable();
            $table->decimal('price', 12, 2);
            $table->integer('year')->nullable();
            $table->string('mileage')->nullable();
            $table->text('description')->nullable();
            $table->json('images')->nullable();
            $table->string('status')->default('pending'); // pending, accepted, rejected
            $table->timestamps();
        });

        Schema::create('car_offer_messages', function (Blueprint $table) {
            $table->id();
            $table->foreignId('car_offer_id')->constrained('car_offers')->cascadeOnDelete();
            $table->foreignId('sender_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('sender_name')->default('مستخدم');
            $table->text('message');
            $table->boolean('is_from_requester')->default(false);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('car_offer_messages');
        Schema::dropIfExists('car_offers');
        Schema::dropIfExists('car_requests');
    }
};
