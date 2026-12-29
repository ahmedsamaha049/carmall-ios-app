<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

// 1. مسارات المصادقة (Auth Routes - محمية بمحدد معدل صارم)
Route::middleware('throttle:login')->group(function () {
    Route::post('/login', [\App\Http\Controllers\Api\AuthController::class, 'login']);
    Route::post('/register', [\App\Http\Controllers\Api\AuthController::class, 'register']);
    Route::post('/auth/google', [\App\Http\Controllers\Api\AuthController::class, 'googleAuth']);
    Route::post('/auth/apple', [\App\Http\Controllers\Api\AuthController::class, 'appleAuth']);
    Route::post('/reset-password', [\App\Http\Controllers\Api\AuthController::class, 'resetPassword']);
});

Route::post('/otp/send', [\App\Http\Controllers\Api\AuthController::class, 'sendOtp'])->middleware('throttle:otp');

// 2. مسارات المركبات والإيجار العامة وخدمة الصور المباشرة (Public Vehicle, Rental & Media Routes)
Route::get('/media-stream', [\App\Http\Controllers\Api\MediaController::class, 'stream']);
Route::get('/media/file/{path}', [\App\Http\Controllers\Api\MediaController::class, 'serve'])->where('path', '.*');
Route::get('/vehicles', [\App\Http\Controllers\Api\VehicleController::class, 'index'])->middleware('throttle:search');
Route::get('/vehicles/{vehicle}', [\App\Http\Controllers\Api\VehicleController::class, 'show']);
Route::get('/rentals', [\App\Http\Controllers\Api\RentalController::class, 'index']);
Route::get('/rentals/{id}', [\App\Http\Controllers\Api\RentalController::class, 'show']);

// 3. مسارات المزادات العامة (عرض فقط)
Route::get('/auctions', [\App\Http\Controllers\Api\AuctionController::class, 'index']);
Route::get('/auctions/{auction}', [\App\Http\Controllers\Api\AuctionController::class, 'show']);

// 4. المعارض والبيانات الوصفية العامة (Showrooms & Metadata)
Route::get('/showrooms', [\App\Http\Controllers\Api\ShowroomController::class, 'index']);
Route::get('/showrooms/{showroom}', [\App\Http\Controllers\Api\ShowroomController::class, 'show']);
Route::get('/metadata/brands', [\App\Http\Controllers\Api\MetaDataController::class, 'getBrands']);
Route::get('/metadata/truck-brands', [\App\Http\Controllers\Api\MetaDataController::class, 'getTruckBrands']);
Route::get('/metadata/heavy-equipment-brands', [\App\Http\Controllers\Api\MetaDataController::class, 'getHeavyEquipmentBrands']);
Route::get('/metadata/equipment-types', [\App\Http\Controllers\Api\MetaDataController::class, 'getEquipmentTypes']);
Route::get('/metadata/truck-types', [\App\Http\Controllers\Api\MetaDataController::class, 'getTruckTypes']);
Route::get('/metadata/countries', [\App\Http\Controllers\Api\MetaDataController::class, 'getCountries']);
Route::get('/metadata/cities', [\App\Http\Controllers\Api\MetaDataController::class, 'getCities']);
Route::get('/metadata/settings', [\App\Http\Controllers\Api\MetaDataController::class, 'getSettings']);
Route::get('/metadata/categories', [\App\Http\Controllers\Api\MetaDataController::class, 'getCategories']);
Route::get('/subscription-plans', [\App\Http\Controllers\Api\SubscriptionPlanController::class, 'index']);

// 5. الإشعارات العامة فقط (بدون تسريب الإشعارات الخاصة)
Route::get('/public-notifications', function () {
    $notifications = \App\Models\AppNotification::whereNull('user_id')->latest()->take(10)->get();
    return response()->json(['status' => 'success', 'data' => $notifications]);
});

// 6. السيارات المطلوبة والعروض (تصفح عام للطلبات فقط)
Route::get('/car-requests', [\App\Http\Controllers\Api\CarRequestController::class, 'index']);
Route::get('/car-requests/{id}', [\App\Http\Controllers\Api\CarRequestController::class, 'show']);
Route::get('/car-requests/{id}/offers', [\App\Http\Controllers\Api\CarRequestController::class, 'getOffers']);

// 7. المسارات المحمية بتسجيل الدخول (Sanctum Authenticated)
Route::middleware('auth:sanctum')->group(function () {
    Route::get('/user', function (Request $request) {
        $user = $request->user();
        $user->load('wallet');
        $user->loadCount(['vehicles', 'auctions', 'bids']);
        return response()->json([
            'status' => 'success',
            'user' => $user,
        ]);
    });

    Route::post('/logout', [\App\Http\Controllers\Api\AuthController::class, 'logout']);
    Route::delete('/user', [\App\Http\Controllers\Api\AuthController::class, 'deleteAccount']);
    Route::post('/profile', [\App\Http\Controllers\Api\AuthController::class, 'updateProfile']);
    Route::post('/user/avatar', [\App\Http\Controllers\Api\AuthController::class, 'uploadAvatar']);
    Route::post('/user/fcm-token', [\App\Http\Controllers\Api\AuthController::class, 'registerDeviceToken']);
    Route::post('/user/notification-sound', [\App\Http\Controllers\Api\AuthController::class, 'updateNotificationSound']);
    Route::get('/my-showroom', [\App\Http\Controllers\Api\ShowroomController::class, 'myShowroom']);
    Route::post('/my-showroom', [\App\Http\Controllers\Api\ShowroomController::class, 'updateMyShowroom']);
    Route::post('/user/complete-onboarding', [\App\Http\Controllers\Api\AuthController::class, 'completeOnboarding']);
    Route::post('/2fa/toggle', [\App\Http\Controllers\Api\AuthController::class, 'toggle2FA']);

    // الإبلاغ والحظر (متطلبات سلامة المحتوى UGC لمتجر Apple و Google Play)
    Route::post('/reports', [\App\Http\Controllers\Api\SafetyController::class, 'report']);
    Route::get('/blocked-users', [\App\Http\Controllers\Api\SafetyController::class, 'blockedUsers']);
    Route::post('/users/{userId}/block', [\App\Http\Controllers\Api\SafetyController::class, 'blockUser']);
    Route::delete('/users/{userId}/block', [\App\Http\Controllers\Api\SafetyController::class, 'unblockUser']);

    // رفع الصور المتعدد الحقيقي
    Route::post('/media/upload', [\App\Http\Controllers\Api\MediaController::class, 'upload']);

    // المحفظة المالية وطلبات تغذية التأمين
    Route::get('/wallet', [\App\Http\Controllers\Api\WalletController::class, 'show']);
    Route::post('/wallet/deposit-request', [\App\Http\Controllers\Api\WalletController::class, 'requestDeposit']);
    Route::post('/wallet/deposit', [\App\Http\Controllers\Api\WalletController::class, 'deposit']);
    Route::post('/wallet/withdraw', [\App\Http\Controllers\Api\WalletController::class, 'withdraw']);

    // المفضلة
    Route::get('/favorites', [\App\Http\Controllers\Api\FavoriteController::class, 'index']);
    Route::post('/favorites/toggle', [\App\Http\Controllers\Api\FavoriteController::class, 'toggle']);

    // الإعلانات والمركبات
    Route::get('/my-vehicles', [\App\Http\Controllers\Api\VehicleController::class, 'myVehicles']);
    Route::post('/vehicles', [\App\Http\Controllers\Api\VehicleController::class, 'store']);
    Route::put('/vehicles/{vehicle}', [\App\Http\Controllers\Api\VehicleController::class, 'update']);
    Route::delete('/vehicles/{vehicle}', [\App\Http\Controllers\Api\VehicleController::class, 'destroy']);

    // الإيجارات
    Route::get('/my-rentals', [\App\Http\Controllers\Api\RentalController::class, 'myRentals']);
    Route::post('/rentals', [\App\Http\Controllers\Api\RentalController::class, 'store']);
    Route::post('/rentals/book', [\App\Http\Controllers\Api\RentalController::class, 'book']);

    // المزادات والمزايدات الحساسة
    Route::post('/auctions', [\App\Http\Controllers\Api\AuctionController::class, 'store']);
    Route::post('/auctions/{auction}/deposit', [\App\Http\Controllers\Api\AuctionController::class, 'payDeposit']);
    Route::post('/auctions/{auction}/bid', [\App\Http\Controllers\Api\AuctionController::class, 'placeBid'])->middleware('throttle:bidding');
    Route::post('/auctions/{auction}/end', [\App\Http\Controllers\Api\AuctionController::class, 'endAuction']);
    Route::get('/my-auctions', [\App\Http\Controllers\Api\AuctionController::class, 'myAuctions']);

    // طلبات السيارات والعروض والمحادثات المحمية
    Route::post('/car-requests', [\App\Http\Controllers\Api\CarRequestController::class, 'store']);
    Route::post('/car-requests/{id}/offers', [\App\Http\Controllers\Api\CarRequestController::class, 'storeOffer']);
    Route::get('/car-offers/{offerId}/messages', [\App\Http\Controllers\Api\CarRequestController::class, 'getMessages']);
    Route::post('/car-offers/{offerId}/messages', [\App\Http\Controllers\Api\CarRequestController::class, 'sendMessage']);

    // المحادثات المباشرة بين المشتري والبائع
    Route::get('/conversations', [\App\Http\Controllers\Api\ConversationController::class, 'index']);
    Route::post('/conversations/start', [\App\Http\Controllers\Api\ConversationController::class, 'startOrGet']);
    Route::get('/conversations/{id}/messages', [\App\Http\Controllers\Api\ConversationController::class, 'messages']);
    Route::post('/conversations/{id}/messages', [\App\Http\Controllers\Api\ConversationController::class, 'send']);

    // الاشتراكات
    Route::post('/subscriptions/subscribe', [\App\Http\Controllers\Api\SubscriptionPlanController::class, 'subscribe']);

    // إشعارات المستخدم وتحديث القراءة
    Route::get('/notifications', function (Request $request) {
        $user = $request->user();
        $notifications = \App\Models\AppNotification::where(function ($q) use ($user) {
            $q->whereNull('user_id')->orWhere('user_id', $user->id);
        })->latest()->take(30)->get();

        return response()->json([
            'status' => 'success',
            'data' => $notifications,
        ]);
    });

    Route::patch('/notifications/{id}/read', function (Request $request, $id) {
        $user = $request->user();
        $notif = \App\Models\AppNotification::where('id', $id)
            ->where(fn ($q) => $q->whereNull('user_id')->orWhere('user_id', $user->id))
            ->firstOrFail();
        $notif->update(['is_read' => true]);
        return response()->json(['status' => 'success']);
    });

    Route::post('/notifications/read-all', function (Request $request) {
        $user = $request->user();
        \App\Models\AppNotification::where('user_id', $user->id)->where('is_read', false)->update(['is_read' => true]);
        return response()->json(['status' => 'success', 'message' => 'تم تحديد جميع الإشعارات كمقروءة']);
    });

    Route::post('/notifications/send', function (Request $request) {
        if ($request->user()->account_type !== 'admin') {
            return response()->json(['status' => 'error', 'message' => 'غير مصرح بإرسال إشعارات عامة'], 403);
        }

        $validated = $request->validate([
            'user_id' => 'nullable|exists:users,id',
            'title' => 'required|string|max:255',
            'body' => 'required|string|max:2000',
            'type' => 'nullable|string|max:50',
            'sound' => 'nullable|string|max:100',
            'action_url' => 'nullable|string|max:255',
            'data' => 'nullable|array',
        ]);

        $notification = \App\Models\AppNotification::create($validated);

        return response()->json([
            'status' => 'success',
            'message' => 'تم إرسال الإشعار بنجاح',
            'data' => $notification,
        ], 201);
    });
});
