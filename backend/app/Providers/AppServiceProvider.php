<?php

namespace App\Providers;

use Illuminate\Support\ServiceProvider;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // 1. الوضع الصارم لـ Eloquent: يمنع N+1 Query، يمنع تجاهل الحقول غير المعرفة، ويمنع الخصائص غير الموجودة
        Model::shouldBeStrict(! $this->app->isProduction());

        // 1b. تنظيف تلقائي لكاش المسارات القديم على الاستضافة المشتركة عند رفع routes/api.php أو routes/web.php أحدث
        $routeCachePath = base_path('bootstrap/cache/routes-v7.php');
        if (is_file($routeCachePath)) {
            $cacheMtime = @filemtime($routeCachePath) ?: 0;
            $apiMtime = @filemtime(base_path('routes/api.php')) ?: 0;
            $webMtime = @filemtime(base_path('routes/web.php')) ?: 0;
            if ($apiMtime > $cacheMtime || $webMtime > $cacheMtime) {
                @unlink($routeCachePath);
            }
        }

        // 2. مراقبة وتسجيل الاستعلامات البطيئة (Slow Query Monitor > 500ms)
        DB::whenQueryingForLongerThan(500, function ($connection) {
            Log::warning("⚠️ استعلام بطيء تم رصده في قاعدة البيانات (> 500ms) على اتصال [{$connection->getName()}]: " . request()->fullUrl());
        });

        // 3. إعداد محددات المعدل المخصصة (Custom High-Concurrency Rate Limiters)
        $this->configureRateLimiters();
    }

    /**
     * تهيئة محددات معدل الطلبات المتقدمة للحماية من Brute-Force والإغراق
     */
    protected function configureRateLimiters(): void
    {
        // أ) محدد عام للـ API (60 طلب/دقيقة لكل مستخدم أو IP)
        RateLimiter::for('api', function (Request $request) {
            return Limit::perMinute(60)->by($request->user()?->id ?: $request->ip());
        });

        // ب) محدد صارم لتسجيل الدخول والمصادقة (5 محاولات لكل IP و 3 محاولات لكل بريد/هاتف)
        RateLimiter::for('login', function (Request $request) {
            $identifier = strtolower($request->input('email') ?? $request->input('login') ?? $request->input('phone') ?? 'unknown');
            return [
                Limit::perMinute(5)->by($request->ip()),
                Limit::perMinute(3)->by($identifier),
            ];
        });

        // ج) محدد حاسم لرسائل التحقق OTP (حماية ميزانية الـ SMS)
        RateLimiter::for('otp', function (Request $request) {
            $phone = $request->input('phone', 'unknown');
            return [
                Limit::perMinute(1)->by($phone),
                Limit::perDay(5)->by($phone),
                Limit::perHour(10)->by($request->ip()),
            ];
        });

        // د) محدد المزايدات اللحظية (Auctions High-Concurrency Bidding: 15 مزايدة في الدقيقة لكل مستخدم)
        RateLimiter::for('bidding', function (Request $request) {
            return Limit::perMinute(15)->by($request->user()?->id ?: $request->ip());
        });

        // هـ) محدد البحث والفلترة (30 طلب بحث/دقيقة لكل مستخدم أو IP)
        RateLimiter::for('search', function (Request $request) {
            return Limit::perMinute(30)->by($request->user()?->id ?: $request->ip());
        });
    }
}
