<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// الصفحات القانونية وصفحة حذف الحساب ومعايير الأطفال الرسمية لمتجر Google Play و App Store
Route::get('/privacy-policy', fn () => view('legal.page', ['slug' => 'privacy', 'title' => 'سياسة الخصوصية']));
Route::get('/terms', fn () => view('legal.page', ['slug' => 'terms', 'title' => 'شروط الاستخدام']));
Route::get('/child-safety', fn () => view('legal.page', ['slug' => 'child-safety', 'title' => 'معايير سلامة الأطفال (CSAE)']));
Route::get('/delete-account', fn () => view('legal.page', ['slug' => 'delete-account', 'title' => 'حذف الحساب والبيانات']));

// روابط عميقة ومشاركة مع معاينة Open Graph لواتساب وفيسبوك وتحويل تلقائي للمتجر (Item 17)
Route::get('/v/{id}', function ($id) {
    $vehicle = \App\Models\Vehicle::findOrFail($id);
    $symbol = match ($vehicle->currency ?? 'LYD') { 'USD' => '$', 'EUR' => '€', default => 'د.ل' };
    $androidStore = \App\Models\AppSetting::getValue('android_store_url', 'https://play.google.com/store/apps/details?id=com.samaha.carmall');
    $iosStore = \App\Models\AppSetting::getValue('ios_store_url', 'https://apps.apple.com/search?term=CarMall');
    $isIos = str_contains(strtolower((string) request()->userAgent()), 'iphone') || str_contains(strtolower((string) request()->userAgent()), 'ipad');
    return view('share.preview', [
        'title' => $vehicle->ad_title ?: "{$vehicle->make} {$vehicle->model} {$vehicle->year}",
        'description' => "السعر: " . number_format((float) $vehicle->price, 0) . " {$symbol} • المدينة: " . ($vehicle->city ?? 'ليبيا'),
        'image' => $vehicle->image_urls[0] ?? asset('images/logo.png'),
        'deepLink' => "carmall://vehicle/{$vehicle->id}",
        'storeUrl' => $isIos ? $iosStore : $androidStore,
        'iosStore' => $iosStore,
        'androidStore' => $androidStore,
    ]);
});

Route::get('/s/{id}', function ($id) {
    $showroom = \App\Models\Showroom::findOrFail($id);
    $androidStore = \App\Models\AppSetting::getValue('android_store_url', 'https://play.google.com/store/apps/details?id=com.samaha.carmall');
    $iosStore = \App\Models\AppSetting::getValue('ios_store_url', 'https://apps.apple.com/search?term=CarMall');
    $isIos = str_contains(strtolower((string) request()->userAgent()), 'iphone') || str_contains(strtolower((string) request()->userAgent()), 'ipad');
    return view('share.preview', [
        'title' => $showroom->name,
        'description' => $showroom->description ?: 'تصفح جميع سيارات وعروض هذا المعرض على منصة CarMall',
        'image' => $showroom->logo_url ?: asset('images/logo.png'),
        'deepLink' => "carmall://showroom/{$showroom->id}",
        'storeUrl' => $isIos ? $iosStore : $androidStore,
        'iosStore' => $iosStore,
        'androidStore' => $androidStore,
    ]);
});

Route::get('/a/{id}', function ($id) {
    $auction = \App\Models\Auction::with('vehicle')->findOrFail($id);
    $v = $auction->vehicle;
    $symbol = match ($auction->currency ?? $v?->currency ?? 'LYD') { 'USD' => '$', 'EUR' => '€', default => 'د.ل' };
    $androidStore = \App\Models\AppSetting::getValue('android_store_url', 'https://play.google.com/store/apps/details?id=com.samaha.carmall');
    $iosStore = \App\Models\AppSetting::getValue('ios_store_url', 'https://apps.apple.com/search?term=CarMall');
    $isIos = str_contains(strtolower((string) request()->userAgent()), 'iphone') || str_contains(strtolower((string) request()->userAgent()), 'ipad');
    return view('share.preview', [
        'title' => 'مزاد مباشر: ' . ($v?->ad_title ?: "{$v?->make} {$v?->model}"),
        'description' => 'أعلى مزايدة حالياً: ' . number_format((float) ($auction->current_bid ?? $auction->start_price), 0) . " {$symbol}",
        'image' => $v?->image_urls[0] ?? asset('images/logo.png'),
        'deepLink' => "carmall://auction/{$auction->id}",
        'storeUrl' => $isIos ? $iosStore : $androidStore,
        'iosStore' => $iosStore,
        'androidStore' => $androidStore,
    ]);
});

Route::get('/.well-known/assetlinks.json', function () {
    return response()->json([
        [
            'relation' => ['delegate_permission/common.handle_all_urls'],
            'target' => [
                'namespace' => 'android_app',
                'package_name' => 'com.samaha.carmall',
                'sha256_cert_fingerprints' => [],
            ],
        ],
    ]);
});

Route::get('/.well-known/apple-app-site-association', function () {
    return response()->json([
        'applinks' => [
            'apps' => [],
            'details' => [
                [
                    'appID' => 'TEAM_ID.com.samaha.carmall',
                    'paths' => ['/v/*', '/s/*', '/a/*'],
                ],
            ],
        ],
    ], 200, ['Content-Type' => 'application/json']);
});

// مسار احتياطي آمن لخدمة الصور المرفوعة إذا كانت الاستضافة المشتركة تمنع storage:link (symlink)
Route::get('/storage/{path}', function (string $path) {
    $baseDir = realpath(storage_path('app/public'));
    $targetPath = $baseDir ? realpath($baseDir . DIRECTORY_SEPARATOR . $path) : false;

    if (! $baseDir || ! $targetPath || ! str_starts_with($targetPath, $baseDir . DIRECTORY_SEPARATOR) || ! is_file($targetPath)) {
        abort(404);
    }

    return response()->file($targetPath, [
        'Cache-Control' => 'public, max-age=31536000',
    ]);
})->where('path', '.*');
