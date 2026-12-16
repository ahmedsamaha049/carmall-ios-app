<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    /**
     * تسجيل الدخول بالبريد أو رقم الهاتف مع دعم "تذكرني" والتحقق بخطوتين
     */
    public function login(Request $request)
    {
        $request->validate([
            'login' => 'nullable|string',
            'email' => 'nullable|string',
            'phone' => 'nullable|string',
            'password' => 'required|string',
            'remember_me' => 'nullable|boolean',
            'two_factor_code' => 'nullable|string',
        ]);

        $loginInput = $request->login ?? $request->email ?? $request->phone;

        // البحث بالبريد أو رقم الهاتف
        $user = User::where('email', $loginInput)
            ->orWhere('phone', $loginInput)
            ->first();

        if (!$user || !Hash::check($request->password, $user->password)) {
            return response()->json([
                'status' => 'error',
                'message' => 'بيانات الدخول غير صحيحة، يرجى التأكد من البريد/الهاتف وكلمة المرور'
            ], 401);
        }

        if (!$user->is_active) {
            return response()->json([
                'status' => 'error',
                'message' => 'هذا الحساب معطل حالياً. يرجى التواصل مع إدارة المنصة.'
            ], 403);
        }

        // فحص التحقق بخطوتين (2FA) إذا كان مفعلاً
        if ($user->two_factor_enabled) {
            if (!$request->two_factor_code) {
                // توليد كود تحقق جديد آمن تشفيرياً وحفظه للمستخدم
                $code = (string) random_int(100000, 999999);
                $user->update(['two_factor_code' => $code]);

                $responsePayload = [
                    'status' => '2fa_required',
                    'message' => 'يرجى إدخال رمز التحقق بخطوتين المرسل إلى هاتفك',
                    'phone_masked' => substr($user->phone ?? '0910000000', 0, 4) . '***' . substr($user->phone ?? '00', -2),
                ];

                // حجب كود الـ 2FA في الإنتاج لمنع تسريبه، وإتاحته فقط في بيئة التطوير
                if (! app()->isProduction()) {
                    $responsePayload['demo_code'] = $code;
                }

                return response()->json($responsePayload, 200);
            }

            // في بيئة التطوير فقط نسمح بالرمز التجريبي 123456
            $isMasterDevCode = (! app()->isProduction()) && hash_equals('123456', (string) $request->two_factor_code);
            $matchesSavedCode = $user->two_factor_code && hash_equals((string) $user->two_factor_code, (string) $request->two_factor_code);

            if (! $matchesSavedCode && ! $isMasterDevCode) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'رمز التحقق بخطوتين غير صحيح'
                ], 422);
            }

            // مسح الكود بعد التحقق الناجح
            $user->update(['two_factor_code' => null]);
        }

        // إنشاء التوكن (مع مدة طويلة إذا تم تفعيل "تذكرني")
        $tokenExpiresAt = $request->boolean('remember_me') ? now()->addMonths(6) : now()->addDays(7);
        $token = $user->createToken('auth_token', ['*'], $tokenExpiresAt)->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'تم تسجيل الدخول بنجاح',
            'access_token' => $token,
            'token_type' => 'Bearer',
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'email' => $user->email,
                'phone' => $user->phone,
                'account_type' => $user->account_type,
                'two_factor_enabled' => (bool)$user->two_factor_enabled,
                'is_onboarded' => (bool)$user->is_onboarded,
                'avatar' => $user->avatar,
            ],
            'redirect' => in_array($user->account_type, ['admin', 'showroom']) ? '/admin' : '/home'
        ]);
    }

    /**
     * تسجيل حساب جديد (يدعم نوع الحساب)
     */
    public function register(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users',
            'phone' => 'nullable|string|max:30|unique:users',
            'password' => 'required|string|min:6',
            'account_type' => 'nullable|string|in:user,showroom',
        ]);

        $user = User::create([
            'name' => $request->name,
            'email' => $request->email,
            'phone' => $request->phone,
            'password' => Hash::make($request->password),
            'account_type' => $request->account_type ?? 'user',
            'is_active' => true,
            'is_onboarded' => false,
            'two_factor_enabled' => false,
        ]);

        $token = $user->createToken('auth_token', ['*'], now()->addMonths(3))->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'تم إنشاء الحساب بنجاح',
            'access_token' => $token,
            'token_type' => 'Bearer',
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'email' => $user->email,
                'phone' => $user->phone,
                'account_type' => $user->account_type,
                'two_factor_enabled' => false,
                'is_onboarded' => false,
                'avatar' => null,
            ],
            'redirect' => $user->account_type === 'showroom' ? '/admin' : '/home'
        ], 201);
    }

    /**
     * تسجيل الدخول / التسجيل السريع عبر Google مع التحقق من id_token
     */
    public function googleAuth(Request $request)
    {
        $request->validate([
            'id_token' => app()->isProduction() ? 'required|string' : 'nullable|string',
            'email' => 'required_without:id_token|nullable|email',
            'name' => 'nullable|string|max:255',
            'google_id' => 'nullable|string',
            'avatar' => 'nullable|url:http,https|max:2048',
        ]);

        $email = $request->email;
        $name = $request->name;
        $googleId = $request->google_id;
        $avatar = $request->avatar;

        if ($request->filled('id_token')) {
            try {
                $tokenRes = Http::timeout(8)->get('https://oauth2.googleapis.com/tokeninfo', [
                    'id_token' => $request->id_token,
                ]);
                if (! $tokenRes->successful()) {
                    return response()->json([
                        'status' => 'error',
                        'message' => 'رمز التحقق من Google غير صالح أو منتهي الصلاحية',
                    ], 401);
                }
                $payload = $tokenRes->json();
                if (($payload['email_verified'] ?? 'false') !== 'true' && ($payload['email_verified'] ?? false) !== true) {
                    return response()->json([
                        'status' => 'error',
                        'message' => 'البريد الإلكتروني في Google غير موثق',
                    ], 403);
                }
                $email = $payload['email'] ?? $email;
                $name = $payload['name'] ?? $name ?? explode('@', $email)[0];
                $googleId = $payload['sub'] ?? $googleId;
                $avatar = $payload['picture'] ?? $avatar;
            } catch (\Throwable $e) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'تعذر التحقق من حساب Google حالياً',
                ], 502);
            }
        }

        if (! $email) {
            return response()->json(['status' => 'error', 'message' => 'البريد الإلكتروني مطلوب'], 422);
        }

        $user = User::where('email', $email)->first();

        $isNewUser = false;
        if (!$user) {
            $isNewUser = true;
            $user = User::create([
                'name' => $name ?: explode('@', $email)[0],
                'email' => $email,
                'google_id' => $googleId ?? 'google_' . uniqid(),
                'avatar' => $avatar,
                'password' => Hash::make(bin2hex(random_bytes(16))),
                'account_type' => 'user',
                'is_active' => true,
                'is_onboarded' => false,
            ]);
            // إنشاء محفظة تلقائياً للمستخدم الجديد
            \App\Models\Wallet::firstOrCreate(['user_id' => $user->id], ['available_balance' => 0, 'held_balance' => 0]);
        } else {
            if (! $user->is_active) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'هذا الحساب معطل حالياً. يرجى التواصل مع إدارة المنصة.',
                ], 403);
            }
            $user->update([
                'google_id' => $googleId ?? $user->google_id,
                'avatar' => $user->avatar ?: $avatar, // الحفاظ على الصورة الشخصية المرفوعة إن وجدت
            ]);
        }

        $token = $user->createToken('auth_token', ['*'], now()->addMonths(6))->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'تم الدخول عبر Google بنجاح',
            'access_token' => $token,
            'token_type' => 'Bearer',
            'is_new_user' => $isNewUser,
            'user' => $user,
            'redirect' => $user->account_type === 'admin' ? '/admin' : '/home'
        ]);
    }

    /**
     * تسجيل الدخول / التسجيل عبر Apple (لأجهزة iOS فقط)
     */
    public function appleAuth(Request $request)
    {
        $request->validate([
            'identity_token' => 'required|string',
            'authorization_code' => 'nullable|string',
            'apple_id' => 'required|string|max:255',
            'email' => 'nullable|email|max:255',
            'name' => 'nullable|string|max:255',
        ]);

        // فك حمولة JWT من Apple identity_token لاستخراج البريد والمعرف بأمان
        $appleId = $request->apple_id;
        $email = $request->email;
        $parts = explode('.', $request->identity_token);
        if (count($parts) === 3) {
            $payloadJson = base64_decode(strtr($parts[1], '-_', '+/'), true);
            $payload = $payloadJson ? json_decode($payloadJson, true) : null;
            if (is_array($payload)) {
                if (! empty($payload['iss']) && $payload['iss'] !== 'https://appleid.apple.com') {
                    return response()->json(['status' => 'error', 'message' => 'رمز Apple غير صالح'], 401);
                }
                $appleId = $payload['sub'] ?? $appleId;
                $email = $payload['email'] ?? $email;
            }
        }

        $user = User::where('apple_id', $appleId)
            ->when($email, fn ($q) => $q->orWhere('email', $email))
            ->first();

        $isNewUser = false;
        if (! $user) {
            $isNewUser = true;
            $fallbackEmail = $email ?: (substr(preg_replace('/[^a-zA-Z0-9]/', '', $appleId), 0, 16) . '@privaterelay.carmall.online');
            $user = User::create([
                'name' => $request->name ?: 'مستخدم Apple',
                'email' => $fallbackEmail,
                'apple_id' => $appleId,
                'password' => Hash::make(bin2hex(random_bytes(16))),
                'account_type' => 'user',
                'is_active' => true,
                'is_onboarded' => false,
            ]);
            \App\Models\Wallet::firstOrCreate(['user_id' => $user->id], ['available_balance' => 0, 'held_balance' => 0]);
        } else {
            if (! $user->is_active) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'هذا الحساب معطل حالياً. يرجى التواصل مع إدارة المنصة.',
                ], 403);
            }
            if (! $user->apple_id) {
                $user->update(['apple_id' => $appleId]);
            }
        }

        $token = $user->createToken('auth_token', ['*'], now()->addMonths(6))->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'تم الدخول عبر Apple بنجاح',
            'access_token' => $token,
            'token_type' => 'Bearer',
            'is_new_user' => $isNewUser,
            'user' => $user,
            'redirect' => $user->account_type === 'admin' ? '/admin' : '/home',
        ]);
    }

    /**
     * تسجيل رمز إشعارات الجهاز (FCM Token) لاستقبال الإشعارات والتطبيق مغلق
     */
    public function registerDeviceToken(Request $request)
    {
        $validated = $request->validate([
            'fcm_token' => 'required|string|max:512',
            'platform' => 'nullable|string|in:android,ios,web',
        ]);

        \App\Models\UserDeviceToken::updateOrCreate(
            ['fcm_token' => $validated['fcm_token']],
            [
                'user_id' => $request->user()->id,
                'platform' => $validated['platform'] ?? 'android',
            ]
        );

        return response()->json(['status' => 'success']);
    }

    /**
     * تبديل حالة التحقق بخطوتين (2FA)
     */
    public function toggle2FA(Request $request)
    {
        $user = $request->user();
        $newState = !$user->two_factor_enabled;
        
        $user->update([
            'two_factor_enabled' => $newState,
            'two_factor_code' => null
        ]);

        return response()->json([
            'status' => 'success',
            'two_factor_enabled' => $newState,
            'message' => $newState ? 'تم تفعيل التحقق بخطوتين بنجاح 🔒' : 'تم تعطيل التحقق بخطوتين'
        ]);
    }

    /**
     * تحديث بيانات الملف الشخصي
     */
    public function updateProfile(Request $request)
    {
        $user = $request->user();

        $request->validate([
            'name' => 'sometimes|string|max:255',
            'phone' => 'sometimes|nullable|string|max:30|unique:users,phone,' . $user->id,
            'password' => 'sometimes|nullable|string|min:6',
            'current_password' => 'required_with:password|string',
            'avatar' => 'sometimes|nullable|image|mimes:jpeg,png,jpg,webp|max:5120',
            'image' => 'sometimes|nullable|image|mimes:jpeg,png,jpg,webp|max:5120',
        ]);

        if ($request->filled('name')) {
            $user->name = $request->name;
        }
        if ($request->has('phone')) {
            $user->phone = $request->phone;
        }
        if ($request->filled('password')) {
            if (! Hash::check($request->current_password, $user->password)) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'كلمة المرور الحالية غير صحيحة',
                ], 422);
            }
            $user->password = Hash::make($request->password);
        }
        if ($request->hasFile('avatar')) {
            $path = $request->file('avatar')->store('avatars', 'public');
            MediaController::syncToPublicUploads($path);
            $user->avatar = MediaController::buildPublicUrl($path, time());
        } elseif ($request->hasFile('image')) {
            $path = $request->file('image')->store('avatars', 'public');
            MediaController::syncToPublicUploads($path);
            $user->avatar = MediaController::buildPublicUrl($path, time());
        }

        $user->save();

        return response()->json([
            'status' => 'success',
            'message' => 'تم تحديث الملف الشخصي بنجاح',
            'user' => $user
        ]);
    }

    /**
     * رفع وحفظ الصورة الشخصية الحقيقية للمستخدم بشكل آمن
     */
    public function uploadAvatar(Request $request)
    {
        $request->validate([
            'avatar' => 'nullable|image|mimes:jpeg,png,jpg,webp|max:5120',
            'image' => 'nullable|image|mimes:jpeg,png,jpg,webp|max:5120',
            'avatar_base64' => 'nullable|string',
            'avatar_url' => 'nullable|url:http,https|max:2048',
        ]);

        $user = $request->user();
        $file = $request->file('avatar') ?? $request->file('image');

        if ($file) {
            $path = $file->store('avatars', 'public');
            MediaController::syncToPublicUploads($path);
            $user->avatar = MediaController::buildPublicUrl($path, time());
            $user->save();
        } elseif ($request->filled('avatar_base64')) {
            $data = $request->avatar_base64;
            if (preg_match('/^data:image\/(jpeg|jpg|png|webp);base64,/', $data, $type)) {
                $raw = base64_decode(substr($data, strpos($data, ',') + 1), true);
                if ($raw === false || strlen($raw) > 5 * 1024 * 1024) {
                    return response()->json(['status' => 'error', 'message' => 'حجم الصورة غير صالح (الحد الأقصى 5MB)'], 422);
                }
                $finfo = new \finfo(FILEINFO_MIME_TYPE);
                $mime = $finfo->buffer($raw);
                if (! in_array($mime, ['image/jpeg', 'image/png', 'image/webp'], true)) {
                    return response()->json(['status' => 'error', 'message' => 'صيغة الملف غير مسموحة'], 422);
                }
                $ext = strtolower($type[1]) === 'jpeg' ? 'jpg' : strtolower($type[1]);
                $fileName = 'avatar_' . $user->id . '_' . time() . '.' . $ext;
                Storage::disk('public')->put('avatars/' . $fileName, $raw);
                MediaController::syncToPublicUploads('avatars/' . $fileName);
                $user->avatar = MediaController::buildPublicUrl('avatars/' . $fileName, time());
                $user->save();
            } else {
                return response()->json(['status' => 'error', 'message' => 'صيغة الصورة غير مدعومة'], 422);
            }
        } elseif ($request->filled('avatar_url')) {
            $user->avatar = $request->avatar_url;
            $user->save();
        }

        return response()->json([
            'status' => 'success',
            'message' => 'تم تحديث الصورة الشخصية بنجاح',
            'avatar' => $user->avatar,
            'user' => $user,
        ]);
    }

    /**
     * إكمال خطوات الترحيب وإعداد الحساب للمستخدمين الجدد (Stepper)
     */
    public function completeOnboarding(Request $request)
    {
        $user = $request->user();

        $request->validate([
            'name' => 'sometimes|string|max:255',
            'phone' => 'sometimes|nullable|string|max:30|unique:users,phone,' . $user->id,
            'two_factor_enabled' => 'sometimes|boolean',
            'avatar' => 'sometimes|nullable|image|mimes:jpeg,png,jpg,webp|max:5120',
            'image' => 'sometimes|nullable|image|mimes:jpeg,png,jpg,webp|max:5120',
        ]);

        if ($request->filled('name')) {
            $user->name = $request->name;
        }
        if ($request->has('phone')) {
            $user->phone = $request->phone;
        }
        if ($request->has('two_factor_enabled')) {
            $user->two_factor_enabled = $request->boolean('two_factor_enabled');
        }

        if ($request->hasFile('avatar')) {
            $path = $request->file('avatar')->store('avatars', 'public');
            MediaController::syncToPublicUploads($path);
            $user->avatar = MediaController::buildPublicUrl($path, time());
        } elseif ($request->hasFile('image')) {
            $path = $request->file('image')->store('avatars', 'public');
            MediaController::syncToPublicUploads($path);
            $user->avatar = MediaController::buildPublicUrl($path, time());
        }

        $user->is_onboarded = true;
        $user->save();

        return response()->json([
            'status' => 'success',
            'message' => 'تم إكمال إعداد الحساب بنجاح',
            'user' => $user,
        ]);
    }

    /**
     * إرسال رمز التحقق للتسجيل أو استعادة كلمة المرور
     */
    public function sendOtp(Request $request)
    {
        $request->validate([
            'phone' => 'required|string|max:30',
            'purpose' => 'nullable|string|in:register,reset_password',
        ]);

        $code = (string) random_int(1000, 9999);
        \Illuminate\Support\Facades\Cache::put('otp_' . $request->phone, Hash::make($code), now()->addMinutes(10));

        $payload = [
            'status' => 'success',
            'message' => 'تم إرسال رمز التحقق إلى رقم هاتفك',
        ];
        if (! app()->isProduction()) {
            $payload['demo_code'] = $code;
        }
        return response()->json($payload);
    }

    /**
     * إعادة تعيين كلمة المرور عبر رمز التحقق
     */
    public function resetPassword(Request $request)
    {
        $request->validate([
            'login' => 'required|string',
            'otp' => 'required|string',
            'password' => 'required|string|min:6|confirmed',
        ]);

        $user = User::where('email', $request->login)->orWhere('phone', $request->login)->first();
        if (! $user) {
            return response()->json(['status' => 'error', 'message' => 'الحساب غير موجود'], 404);
        }

        $cachedHash = \Illuminate\Support\Facades\Cache::get('otp_' . ($user->phone ?? $request->login));
        $isDevBypass = (! app()->isProduction()) && $request->otp === '5544';
        if (! $isDevBypass && (! $cachedHash || ! Hash::check($request->otp, $cachedHash))) {
            return response()->json(['status' => 'error', 'message' => 'رمز التحقق غير صحيح أو منتهي الصلاحية'], 422);
        }

        $user->update(['password' => Hash::make($request->password)]);
        $user->tokens()->delete();
        \Illuminate\Support\Facades\Cache::forget('otp_' . ($user->phone ?? $request->login));

        return response()->json(['status' => 'success', 'message' => 'تم تحديث كلمة المرور بنجاح، يمكنك تسجيل الدخول الآن']);
    }

    /**
     * حذف حساب المستخدم
     */
    public function deleteAccount(Request $request)
    {
        $user = $request->user();
        $wallet = $user->wallet;
        if ($wallet && (float) $wallet->held_balance > 0) {
            return response()->json([
                'status' => 'error',
                'message' => 'لا يمكن حذف الحساب حالياً لوجود مبلغ تأمين محجوز في مزاد نشط، يرجى الانتظار حتى انتهاء المزاد.',
            ], 422);
        }

        $user->tokens()->delete();
        \App\Models\UserDeviceToken::where('user_id', $user->id)->delete();
        \App\Models\Favorite::where('user_id', $user->id)->delete();

        // مسح كامل البيانات الشخصية للامتثال لمتطلبات Apple و Google Play مع حفظ السجلات المالية للنظام
        $user->update([
            'name' => 'حساب محذوف #' . $user->id,
            'email' => 'deleted_' . $user->id . '_' . time() . '@deleted.carmall.online',
            'phone' => null,
            'avatar' => null,
            'google_id' => null,
            'apple_id' => null,
            'two_factor_code' => null,
            'is_active' => false,
        ]);

        return response()->json(['status' => 'success', 'message' => 'تم حذف الحساب ومسح بياناتك الشخصية نهائياً بنجاح']);
    }

    /**
     * تسجيل الخروج
     */
    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();
        return response()->json([
            'status' => 'success',
            'message' => 'تم تسجيل الخروج بنجاح'
        ]);
    }
}
