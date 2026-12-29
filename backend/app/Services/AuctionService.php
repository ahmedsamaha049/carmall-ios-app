<?php

namespace App\Services;

use App\Models\Auction;
use App\Models\Bid;
use App\Models\User;
use App\Models\Wallet;
use App\Models\WalletTransaction;
use Carbon\Carbon;
use Exception;
use Illuminate\Support\Facades\DB;

class AuctionService
{
    /**
     * حجز مبلغ التأمين من المحفظة مع قفل ذري ومنع الخصم المزدوج
     */
    public function holdDeposit(User $user, Auction $auction): bool
    {
        $depositAmount = (float) ($auction->deposit_amount ?? 0);
        if ($depositAmount <= 0) {
            return true;
        }

        return DB::transaction(function () use ($user, $auction, $depositAmount) {
            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
            if (! $wallet) {
                $wallet = Wallet::create([
                    'user_id' => $user->id,
                    'available_balance' => 0,
                    'held_balance' => 0,
                ]);
                $wallet = Wallet::where('id', $wallet->id)->lockForUpdate()->first();
            }

            // التحقق مما إذا كان التأمين محجوزاً بالفعل لهذا المزاد ولم يتم فكه أو خصمه
            $existingHold = WalletTransaction::where('wallet_id', $wallet->id)
                ->where('reference_id', 'auction_' . $auction->id)
                ->where('type', 'hold')
                ->exists();

            $alreadySettled = WalletTransaction::where('wallet_id', $wallet->id)
                ->where('reference_id', 'auction_' . $auction->id)
                ->whereIn('type', ['unfreeze', 'deduct'])
                ->exists();

            if ($existingHold && ! $alreadySettled) {
                return true;
            }

            if ((float) $wallet->available_balance < $depositAmount) {
                throw new Exception('رصيد المحفظة المتاح (' . number_format((float) $wallet->available_balance, 0) . ' د.ل) غير كافٍ لسداد تأمين الدخول (' . number_format($depositAmount, 0) . ' د.ل).');
            }

            $wallet->available_balance = (float) $wallet->available_balance - $depositAmount;
            $wallet->held_balance = (float) $wallet->held_balance + $depositAmount;
            $wallet->save();

            WalletTransaction::create([
                'wallet_id' => $wallet->id,
                'type' => 'hold',
                'amount' => $depositAmount,
                'reference_id' => 'auction_' . $auction->id,
                'description' => 'حجز تأمين دخول المزاد #' . $auction->id,
            ]);

            return true;
        });
    }

    /**
     * فك تجميد وإرجاع التأمين للمحفظة المتاحة (لغير الفائزين أو عند الإلغاء/انتهاء المزاد بدون عروض)
     */
    public function unfreezeDeposit(User $user, Auction $auction): bool
    {
        return DB::transaction(function () use ($user, $auction) {
            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
            if (! $wallet) {
                return false;
            }

            $hold = WalletTransaction::where('wallet_id', $wallet->id)
                ->where('reference_id', 'auction_' . $auction->id)
                ->where('type', 'hold')
                ->latest('id')
                ->first();

            if (! $hold) {
                return false;
            }

            $alreadyProcessed = WalletTransaction::where('wallet_id', $wallet->id)
                ->where('reference_id', 'auction_' . $auction->id)
                ->whereIn('type', ['unfreeze', 'deduct'])
                ->where('id', '>', $hold->id)
                ->exists();

            if ($alreadyProcessed) {
                return true;
            }

            $refundAmount = (float) $hold->amount;
            $wallet->held_balance = max(0.0, (float) $wallet->held_balance - $refundAmount);
            $wallet->available_balance = (float) $wallet->available_balance + $refundAmount;
            $wallet->save();

            WalletTransaction::create([
                'wallet_id' => $wallet->id,
                'type' => 'unfreeze',
                'amount' => $refundAmount,
                'reference_id' => 'auction_' . $auction->id,
                'description' => 'استرداد تأمين المزاد #' . $auction->id,
            ]);

            return true;
        });
    }

    /**
     * خصم التأمين المحجوز من الفائز كدفعة مقدمة عند الترسية
     */
    public function deductDeposit(User $user, Auction $auction, string $description = 'خصم تأمين الفوز بالمزاد'): bool
    {
        return DB::transaction(function () use ($user, $auction, $description) {
            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
            if (! $wallet) {
                return false;
            }

            $hold = WalletTransaction::where('wallet_id', $wallet->id)
                ->where('reference_id', 'auction_' . $auction->id)
                ->where('type', 'hold')
                ->latest('id')
                ->first();

            if (! $hold) {
                return false;
            }

            $alreadyProcessed = WalletTransaction::where('wallet_id', $wallet->id)
                ->where('reference_id', 'auction_' . $auction->id)
                ->whereIn('type', ['unfreeze', 'deduct'])
                ->where('id', '>', $hold->id)
                ->exists();

            if ($alreadyProcessed) {
                return true;
            }

            $deductAmount = (float) $hold->amount;
            $wallet->held_balance = max(0.0, (float) $wallet->held_balance - $deductAmount);
            $wallet->save();

            WalletTransaction::create([
                'wallet_id' => $wallet->id,
                'type' => 'deduct',
                'amount' => -$deductAmount,
                'reference_id' => 'auction_' . $auction->id,
                'description' => $description . ' #' . $auction->id,
            ]);

            return true;
        });
    }

    /**
     * تقديم مزايدة عبر الخدمة
     */
    public function placeBid(User $user, Auction $auction, float $amount): Bid
    {
        $now = Carbon::now();

        if ($auction->status !== 'live') {
            throw new Exception('هذا المزاد غير نشط حالياً.');
        }

        if ($auction->ends_at && $now->greaterThanOrEqualTo($auction->ends_at)) {
            throw new Exception('انتهى وقت المزاد.');
        }

        $minBid = $auction->bids()->exists()
            ? ((float) $auction->current_bid + (float) $auction->step_value)
            : (float) ($auction->current_bid ?? $auction->start_price);

        if ($amount < $minBid) {
            throw new Exception("الحد الأدنى للمزايدة هو {$minBid} د.ل.");
        }

        return DB::transaction(function () use ($user, $auction, $amount, $now) {
            $this->holdDeposit($user, $auction);

            $bid = Bid::create([
                'auction_id' => $auction->id,
                'user_id' => $user->id,
                'amount' => $amount,
            ]);

            $auction->current_bid = $amount;

            // Anti-Sniping: تمديد تلقائي من الإعدادات (الافتراضي دقيقتان) بعد آخر مزايدة في مرحلة الحسم
            $snipingSeconds = max(30, (int) \App\Models\AppSetting::getValue('auction_sniping_seconds', '120'));
            $endsAt = Carbon::parse($auction->ends_at);
            $secondsRemaining = $now->diffInSeconds($endsAt, false);
            if ($secondsRemaining > 0 && $secondsRemaining < $snipingSeconds) {
                $auction->ends_at = $now->copy()->addSeconds($snipingSeconds);
            }

            $auction->save();

            try {
                event(new \App\Events\BidPlaced($auction, $bid));
            } catch (\Throwable $e) {
                // تجاهل أخطاء البث في الاستضافات المشتركة التي لا تشغل WebSocket
            }

            return $bid;
        });
    }

    /**
     * إنهاء وترسية المزاد وتسوية كافة التأمينات المحجوزة (بما في ذلك من دفع التأمين ولم يزايد)
     */
    public function closeAuction(Auction $auction): bool
    {
        return DB::transaction(function () use ($auction) {
            $lockedAuction = Auction::where('id', $auction->id)->lockForUpdate()->first();
            if (! $lockedAuction || in_array($lockedAuction->status, ['completed', 'cancelled'], true)) {
                return false;
            }

            $highestBid = $lockedAuction->bids()->orderByDesc('amount')->first();

            if ($highestBid) {
                $lockedAuction->winner_id = $highestBid->user_id;
                $lockedAuction->current_bid = $highestBid->amount;
            }
            $lockedAuction->status = 'completed';
            $lockedAuction->save();

            // جلب جميع المحافظ التي قامت بحجز تأمين لهذا المزاد (سواء زايدوا أم لم يزايدوا)
            $this->settleHeldDeposits($lockedAuction, $lockedAuction->status === 'cancelled');

            $auction->refresh();

            return true;
        });
    }

    /**
     * تسوية جميع التأمينات المحجوزة لمزاد معين (خصم الفائز وإرجاع الباقي، أو إرجاع الجميع عند الإلغاء)
     */
    public function settleHeldDeposits(Auction $auction, bool $refundAll = false): void
    {
        if (! $refundAll && ! $auction->winner_id) {
            $highestBid = $auction->bids()->orderByDesc('amount')->first();
            if ($highestBid) {
                $auction->winner_id = $highestBid->user_id;
                $auction->current_bid = $highestBid->amount;
                $auction->saveQuietly();
            }
        }

        $holdWalletIds = WalletTransaction::where('reference_id', 'auction_' . $auction->id)
            ->where('type', 'hold')
            ->pluck('wallet_id')
            ->unique();

        $wallets = Wallet::with('user')->whereIn('id', $holdWalletIds)->get();

        foreach ($wallets as $wallet) {
            if (! $wallet->user) {
                continue;
            }
            if (! $refundAll && $auction->winner_id && $wallet->user_id === $auction->winner_id) {
                $this->deductDeposit($wallet->user, $auction);
            } else {
                $this->unfreezeDeposit($wallet->user, $auction);
            }
        }
    }

    /**
     * إلغاء المزاد وإرجاع التأمينات المحجوزة لكافة المشاركين بالكامل
     */
    public function cancelAuction(Auction $auction): bool
    {
        return DB::transaction(function () use ($auction) {
            $lockedAuction = Auction::where('id', $auction->id)->lockForUpdate()->first();
            if (! $lockedAuction || $lockedAuction->status === 'cancelled') {
                return false;
            }

            $lockedAuction->status = 'cancelled';
            $lockedAuction->winner_id = null;
            $lockedAuction->save();

            $holdWalletIds = WalletTransaction::where('reference_id', 'auction_' . $lockedAuction->id)
                ->where('type', 'hold')
                ->pluck('wallet_id')
                ->unique();

            $wallets = Wallet::with('user')->whereIn('id', $holdWalletIds)->get();

            foreach ($wallets as $wallet) {
                if ($wallet->user) {
                    $this->unfreezeDeposit($wallet->user, $lockedAuction);
                }
            }

            $auction->refresh();

            return true;
        });
    }

    /**
     * مزامنة حالات المزادات تلقائياً (تفعيل المزادات القادمة التي حان وقتها + إغلاق المنتهية)
     * يعمل مع Cron أو بشكل كسول (Lazy) على الاستضافات المشتركة بدون الحاجة لـ Daemon
     */
    public function syncAuctionStatuses(): array
    {
        $now = Carbon::now();

        // 1. تحويل المزادات القادمة التي حان وقتها إلى نشطة
        $activated = Auction::where('status', 'upcoming')
            ->where('starts_at', '<=', $now)
            ->where('ends_at', '>', $now)
            ->update(['status' => 'live']);

        // 2. إغلاق المزادات النشطة أو القادمة التي انتهى وقتها مع تسوية التأمينات
        $expiredAuctions = Auction::whereIn('status', ['live', 'upcoming'])
            ->where('ends_at', '<=', $now)
            ->get();

        $closed = 0;
        foreach ($expiredAuctions as $expired) {
            if ($this->closeAuction($expired)) {
                $closed++;
            }
        }

        return ['activated' => $activated, 'closed' => $closed];
    }
}
