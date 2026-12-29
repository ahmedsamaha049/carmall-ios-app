<?php

namespace App\Services;

use App\Models\AppSetting;
use App\Models\Auction;
use App\Models\Subscription;
use App\Models\SubscriptionPlan;
use App\Models\User;
use App\Models\Vehicle;
use Carbon\Carbon;

class SubscriptionQuotaService
{
    /**
     * جلب الاشتراك الفعّال للمستخدم (مباشر عبر user_id أو عبر showroom_id)
     */
    public function getActiveSubscription(User $user): ?Subscription
    {
        return Subscription::with('plan')
            ->where('status', 'active')
            ->where('ends_at', '>=', now())
            ->where(function ($q) use ($user) {
                $q->where('user_id', $user->id);
                if ($user->showroom?->id) {
                    $q->orWhere('showroom_id', $user->showroom->id);
                }
            })
            ->latest('ends_at')
            ->first();
    }

    /**
     * حساب حدود الباقة النشطة أو المجانية الافتراضية والاستهلاك الشهري الحقيقي
     */
    public function getQuotaSummary(User $user): array
    {
        $isAdmin = $user->account_type === 'admin';
        $activeSub = $this->getActiveSubscription($user);
        $plan = $activeSub?->plan;

        // محاولة مطابقة الباقة بالاسم إذا كان اشتراكاً قديماً بدون subscription_plan_id
        if (! $plan && $activeSub?->plan_name) {
            $plan = SubscriptionPlan::where('name_ar', $activeSub->plan_name)->first();
        }

        $windowStart = $activeSub?->starts_at
            ? Carbon::parse($activeSub->starts_at)
            : now()->startOfMonth();

        if ($isAdmin) {
            $maxAds = -1;
            $maxAuctions = -1;
            $maxFeatured = -1;
            $verified = true;
            $planName = 'إدارة النظام (غير محدود)';
        } elseif ($plan) {
            $maxAds = (int) $plan->max_ads;
            $maxAuctions = (int) $plan->max_auctions;
            $maxFeatured = (int) $plan->max_featured_ads;
            $verified = (bool) $plan->grants_verified_badge;
            $planName = $plan->name_ar;
        } else {
            // الباقة المجانية الافتراضية القابلة للتعديل من AppSettings
            $maxAds = (int) AppSetting::getValue('free_plan_max_ads', '3');
            $maxAuctions = (int) AppSetting::getValue('free_plan_max_auctions', '1');
            $maxFeatured = (int) AppSetting::getValue('free_plan_max_featured_ads', '0');
            $verified = false;
            $planName = 'الباقة المجانية';
        }

        $usedAds = Vehicle::where('user_id', $user->id)
            ->where('is_auction', false)
            ->where('created_at', '>=', $windowStart)
            ->count();

        $usedFeatured = Vehicle::where('user_id', $user->id)
            ->where('is_featured', true)
            ->where('created_at', '>=', $windowStart)
            ->count();

        $usedAuctions = Auction::where('seller_id', $user->id)
            ->where('created_at', '>=', $windowStart)
            ->count();

        return [
            'has_active_subscription' => $activeSub !== null,
            'subscription_id' => $activeSub?->id,
            'plan_id' => $plan?->id,
            'plan_name' => $planName,
            'ends_at' => $activeSub?->ends_at?->toIso8601String(),
            'max_ads' => $maxAds,
            'used_ads' => $usedAds,
            'remaining_ads' => $maxAds < 0 ? -1 : max(0, $maxAds - $usedAds),
            'max_auctions' => $maxAuctions,
            'used_auctions' => $usedAuctions,
            'remaining_auctions' => $maxAuctions < 0 ? -1 : max(0, $maxAuctions - $usedAuctions),
            'max_featured_ads' => $maxFeatured,
            'used_featured_ads' => $usedFeatured,
            'remaining_featured_ads' => $maxFeatured < 0 ? -1 : max(0, $maxFeatured - $usedFeatured),
            'grants_verified_badge' => $verified,
        ];
    }

    /**
     * التحقق من قدرة المستخدم على نشر إعلان بيع أو إيجار جديد
     */
    public function canCreateAd(User $user): array
    {
        if ($user->account_type === 'admin') {
            return ['allowed' => true, 'auto_feature' => true, 'message' => null];
        }

        $quota = $this->getQuotaSummary($user);
        if ($quota['max_ads'] >= 0 && $quota['used_ads'] >= $quota['max_ads']) {
            return [
                'allowed' => false,
                'auto_feature' => false,
                'message' => "لقد وصلت للحد الأقصى المسموح ({$quota['max_ads']} إعلانات) ضمن «{$quota['plan_name']}». قم بترقية باقتك لنشر المزيد من الإعلانات.",
            ];
        }

        $autoFeature = $quota['max_featured_ads'] < 0 || $quota['used_featured_ads'] < $quota['max_featured_ads'];

        return ['allowed' => true, 'auto_feature' => $autoFeature, 'message' => null];
    }

    /**
     * التحقق من قدرة المستخدم على إنشاء مزاد جديد
     */
    public function canCreateAuction(User $user): array
    {
        if ($user->account_type === 'admin') {
            return ['allowed' => true, 'auto_feature' => true, 'message' => null];
        }

        $quota = $this->getQuotaSummary($user);
        if ($quota['max_auctions'] >= 0 && $quota['used_auctions'] >= $quota['max_auctions']) {
            $msg = $quota['max_auctions'] === 0
                ? "باقتك الحالية «{$quota['plan_name']}» لا تشمل إنشاء مزادات مباشرة. يرجى الترقية إلى الباقة الذهبية أو أعلى."
                : "لقد وصلت للحد الأقصى المسموح ({$quota['max_auctions']} مزادات) ضمن «{$quota['plan_name']}». قم بترقية باقتك لإنشاء مزادات إضافية.";
            return [
                'allowed' => false,
                'auto_feature' => false,
                'message' => $msg,
            ];
        }

        $autoFeature = $quota['max_featured_ads'] < 0 || $quota['used_featured_ads'] < $quota['max_featured_ads'];

        return ['allowed' => true, 'auto_feature' => $autoFeature, 'message' => null];
    }
}
