<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Showroom;
use App\Models\Subscription;
use App\Models\SubscriptionPlan;
use App\Models\Wallet;
use App\Models\WalletTransaction;
use App\Services\SubscriptionQuotaService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

class SubscriptionPlanController extends Controller
{
    public function index(Request $request, SubscriptionQuotaService $quotaService)
    {
        $user = $request->user('sanctum') ?? $request->user();
        $accountType = $request->filled('account_type')
            ? (string) $request->query('account_type')
            : ($user?->account_type ?? 'individual');

        if (! in_array($accountType, ['individual', 'showroom', 'both'], true)) {
            $accountType = 'individual';
        }

        $plans = Cache::remember("subscription_plans_{$accountType}", 1800, function () use ($accountType) {
            return SubscriptionPlan::active()
                ->forAccountType($accountType)
                ->orderBy('sort_order', 'asc')
                ->get();
        });

        $quota = $user ? $quotaService->getQuotaSummary($user) : null;

        return response()->json([
            'status' => 'success',
            'account_type' => $accountType,
            'count' => $plans->count(),
            'data' => $plans,
            'quota' => $quota,
            'current_subscription' => $quota && $quota['has_active_subscription'] ? $quota : null,
        ]);
    }

    public function subscribe(Request $request)
    {
        $request->validate([
            'plan_id' => 'required|exists:subscription_plans,id',
            'showroom_name' => 'nullable|string|max:150',
        ]);

        $plan = SubscriptionPlan::findOrFail($request->plan_id);
        $user = $request->user();

        if (! $user) {
            return response()->json(['status' => 'error', 'message' => 'يجب تسجيل الدخول للاشتراك'], 401);
        }

        // حصر باقة 450 د.ل (باقة سوبر ذهب للمعارض والشركات) لحسابات المعارض والشركات فقط
        $isShowroomPlan = $plan->account_type === 'showroom'
            || $plan->slug === 'showroom_super_gold'
            || (float) $plan->price >= 450.0;
        if ($isShowroomPlan && ! in_array($user->account_type, ['showroom', 'admin'], true)) {
            return response()->json([
                'status' => 'error',
                'message' => 'باقة 450 د.ل مخصصة حصرياً لحسابات المعارض والشركات المعتمدة فقط.',
            ], 403);
        }

        DB::beginTransaction();
        try {
            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
            if (! $wallet) {
                $wallet = Wallet::create([
                    'user_id' => $user->id,
                    'available_balance' => 0,
                    'held_balance' => 0,
                ]);
            }

            if ((float) $plan->price > 0) {
                if ((float) $wallet->available_balance < (float) $plan->price) {
                    DB::rollBack();
                    return response()->json([
                        'status' => 'error',
                        'message' => 'رصيد المحفظة المتاح (' . number_format($wallet->available_balance, 0) . ' د.ل) غير كافٍ للاشتراك بالباقة (' . number_format($plan->price, 0) . ' د.ل). يرجى شحن المحفظة أولاً.',
                    ], 400);
                }

                $wallet->decrement('available_balance', $plan->price);

                WalletTransaction::create([
                    'wallet_id' => $wallet->id,
                    'amount' => -$plan->price,
                    'type' => 'subscription',
                    'reference_id' => 'plan_' . $plan->id,
                    'description' => 'اشتراك في ' . $plan->name_ar,
                ]);
            }

            // ربط الاشتراك بالمعرض فقط إذا كان الحساب معرضاً أو كانت الباقة للمعارض (دون إنشاء معارض وهمية للأفراد)
            $showroomId = $user->showroom?->id;
            if ($plan->account_type === 'showroom' && ! $showroomId) {
                $showroom = Showroom::firstOrCreate(
                    ['user_id' => $user->id],
                    [
                        'name' => $request->input('showroom_name', $user->name),
                        'description' => 'معرض معتمد على منصة CarMall',
                        'is_active' => true,
                    ]
                );
                $showroomId = $showroom->id;
            }

            // إلغاء أي اشتراك سابق نشط للمستخدم قبل تفعيل الباقة الجديدة
            Subscription::where('user_id', $user->id)
                ->where('status', 'active')
                ->update(['status' => 'expired']);

            $subscription = Subscription::create([
                'user_id' => $user->id,
                'showroom_id' => $showroomId,
                'subscription_plan_id' => $plan->id,
                'plan_name' => $plan->name_ar,
                'price' => $plan->price,
                'starts_at' => now(),
                'ends_at' => now()->addDays($plan->duration_days),
                'status' => 'active',
            ]);

            if ($plan->account_type === 'showroom' && $user->account_type !== 'admin') {
                $user->account_type = 'showroom';
                $user->save();
            }

            DB::commit();

            $quota = app(SubscriptionQuotaService::class)->getQuotaSummary($user->fresh());

            return response()->json([
                'status' => 'success',
                'message' => 'تم تفعيل ' . $plan->name_ar . ' بنجاح! تمتع بجميع المزايا الحصرية.',
                'data' => [
                    'plan' => $plan,
                    'subscription' => $subscription,
                    'quota' => $quota,
                    'wallet_balance' => (float) $wallet->fresh()->available_balance,
                ],
            ]);
        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json([
                'status' => 'error',
                'message' => 'حدث خطأ أثناء تفعيل الاشتراك: ' . $e->getMessage(),
            ], 500);
        }
    }
}
