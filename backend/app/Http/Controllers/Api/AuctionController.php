<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use App\Models\Auction;
use App\Models\Bid;
use App\Models\BlockedUser;
use App\Models\Brand;
use App\Models\Category;
use App\Models\User;
use App\Models\Vehicle;
use App\Models\WalletTransaction;
use App\Services\AuctionService;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

class AuctionController extends Controller
{
    public function __construct(protected AuctionService $auctionService) {}

    /**
     * قائمة المزادات مع دعم التصفية بحالة المزاد بدون استعلامات N+1
     */
    public function index(Request $request)
    {
        Cache::remember('auctions_lazy_sync', 2, fn () => $this->auctionService->syncAuctionStatuses());

        $query = Auction::with(['vehicle', 'winner:id,name,avatar', 'seller:id,name,avatar'])
            ->withCount('bids');

        if ($authUser = $request->user('sanctum')) {
            $blockedIds = BlockedUser::where('user_id', $authUser->id)->pluck('blocked_user_id');
            if ($blockedIds->isNotEmpty()) {
                $query->whereNotIn('seller_id', $blockedIds);
            }
        }

        if ($request->filled('status')) {
            $status = strtolower($request->status);
            if (in_array($status, ['active', 'live', 'مباشر', 'نشط'])) {
                $query->where('status', 'live');
            } elseif (in_array($status, ['upcoming', 'قادم'])) {
                $query->where('status', 'upcoming');
            } elseif (in_array($status, ['ended', 'completed', 'منتهي'])) {
                $query->where('status', 'completed');
            }
        } else {
            // إخفاء المزادات التي بانتظار موافقة الأدمن أو المرفوضة عن القائمة العامة
            $query->whereIn('status', ['live', 'upcoming', 'completed']);
        }

        $auctions = $query->latest()->paginate((int) $request->get('per_page', 20));
        $brandsMap = Cache::remember('brands_icon_map', 3600, fn () => Brand::pluck('icon', 'name')->toArray());

        $auctions->getCollection()->transform(function ($auction) use ($brandsMap) {
            $vehicle = $auction->vehicle;
            if ($vehicle) {
                $vehicle->brand_logo = isset($brandsMap[$vehicle->make]) ? url($brandsMap[$vehicle->make]) : null;
            }

            $now = Carbon::now();
            $endsAt = Carbon::parse($auction->ends_at);
            $startsAt = Carbon::parse($auction->starts_at);

            $auction->is_live = ($auction->status === 'live') && $now->between($startsAt, $endsAt);
            $auction->is_ended = ($auction->status === 'completed') || $now->greaterThan($endsAt);
            $auction->is_upcoming = ($auction->status === 'upcoming') || $now->lessThan($startsAt);
            $auction->server_now = $now->toIso8601String();
            $auction->server_now_ms = $now->getTimestampMs();
            $auction->remaining_seconds = max(0, (int) $now->diffInSeconds($endsAt, false));
            $auction->starts_in_seconds = max(0, (int) $now->diffInSeconds($startsAt, false));
            $auction->bids_count = (int) ($auction->bids_count ?? 0);
            $auction->highest_bid = (float) ($auction->current_bid ?? $auction->start_price);

            return $auction;
        });

        return response()->json([
            'status' => 'success',
            'data' => $auctions->items(),
            'current_page' => $auctions->currentPage(),
            'last_page' => $auctions->lastPage(),
            'total' => $auctions->total(),
        ]);
    }

    /**
     * استرجاع تفاصيل مزاد محدد مع سجل المزايدات وصور المستخدمين الحقيقية وأدوارهم
     */
    public function show(Request $request, $id)
    {
        $precheck = Auction::find($id);
        if ($precheck && in_array($precheck->status, ['live', 'upcoming'], true)) {
            $nowPre = Carbon::now();
            if ($precheck->ends_at && $nowPre->greaterThanOrEqualTo($precheck->ends_at)) {
                $this->auctionService->closeAuction($precheck);
            } elseif ($precheck->status === 'upcoming' && $precheck->starts_at && $nowPre->greaterThanOrEqualTo($precheck->starts_at)) {
                $precheck->update(['status' => 'live']);
            }
        } else {
            Cache::remember('auctions_lazy_sync', 2, fn () => $this->auctionService->syncAuctionStatuses());
        }

        $auction = Auction::with([
            'vehicle',
            'seller:id,name,phone,avatar',
            'winner:id,name,phone,avatar',
            'bids' => fn ($q) => $q->with('user:id,name,avatar,phone')->latest('amount')->take(50),
        ])->find($id);

        if (! $auction) {
            return response()->json(['status' => 'error', 'message' => 'المزاد غير موجود'], 404);
        }

        $brandsMap = Cache::remember('brands_icon_map', 3600, fn () => Brand::pluck('icon', 'name')->toArray());
        if ($auction->vehicle) {
            $auction->vehicle->brand_logo = isset($brandsMap[$auction->vehicle->make])
                ? url($brandsMap[$auction->vehicle->make])
                : null;
        }

        $currentUser = $request->user('sanctum') ?? $request->user();
        $sortedBids = $auction->bids;
        $highestBid = $sortedBids->first();

        $bids = $sortedBids->map(function ($bid) use ($highestBid, $currentUser) {
            $isTop = $highestBid && ($bid->id === $highestBid->id);
            $isCurrentUser = $currentUser && ($bid->user_id === $currentUser->id);

            return [
                'id' => $bid->id,
                'amount' => (float) $bid->amount,
                'user_name' => $bid->user->name ?? 'مزايد معتمد',
                'name' => $bid->user->name ?? 'مزايد معتمد',
                'user_id' => $bid->user_id,
                'time' => Carbon::parse($bid->created_at)->diffForHumans(),
                'time_ago' => Carbon::parse($bid->created_at)->diffForHumans(),
                'created_at' => $bid->created_at->toIso8601String(),
                'is_top' => $isTop,
                'is_me' => $isCurrentUser,
                // استخدام الصورة الشخصية الحقيقية المرفوعة في ملف المستخدم
                'avatar' => $bid->user?->avatar,
            ];
        })->values();

        $currentBid = (float) ($auction->current_bid ?? $auction->start_price);
        $step = max(1.0, (float) ($auction->step_value ?? 2500));

        // تحديد دور المستخدم الحالي بدقة (بائع / مزايد دفع التأمين / مشاهد)
        $userRole = 'spectator';
        $isDepositPaid = false;
        if ($currentUser) {
            $sellerId = $auction->seller_id ?? $auction->vehicle?->user_id;
            if ($sellerId && $sellerId === $currentUser->id) {
                $userRole = 'seller';
            } else {
                $hasBid = $sortedBids->contains('user_id', $currentUser->id);
                $hasHold = $currentUser->wallet
                    ? WalletTransaction::where('wallet_id', $currentUser->wallet->id)
                        ->where('reference_id', 'auction_' . $auction->id)
                        ->where('type', 'hold')
                        ->exists()
                    : false;
                if ($hasBid || $hasHold) {
                    $userRole = 'active_bidder';
                    $isDepositPaid = true;
                }
            }
        }

        $sellerInfo = $auction->vehicle?->advertiser_info ?? [];

        return response()->json([
            'status' => 'success',
            'user_role' => $userRole,
            'is_deposit_paid' => $isDepositPaid,
            'auction' => [
                'id' => $auction->id,
                'seller_id' => $auction->seller_id ?? $auction->vehicle?->user_id,
                'title' => $auction->vehicle ? ($auction->vehicle->ad_title ?? "{$auction->vehicle->make} {$auction->vehicle->model}") : 'مزاد مباشر',
                'make' => $auction->vehicle->make ?? '',
                'model' => $auction->vehicle->model ?? '',
                'year' => $auction->vehicle->year ?? (int) date('Y'),
                'mileage' => $auction->vehicle->mileage ?? '0 كم',
                'location' => $auction->vehicle->city ?? $auction->vehicle->neighborhood ?? 'طرابلس',
                'condition' => $auction->vehicle->condition ?? 'مستعمل',
                'body_type' => $auction->vehicle->body_type ?? 'سيدان',
                'regional_specs' => $auction->vehicle->regional_specs ?? 'خليجي',
                'engine_size' => $auction->vehicle->engine_capacity ?? '',
                'engine_capacity' => $auction->vehicle->engine_capacity ?? '',
                'transmission' => $auction->vehicle->transmission ?? 'أوتوماتيك',
                'fuel_type' => $auction->vehicle->fuel_type ?? 'بنزين',
                'exterior_color' => $auction->vehicle->exterior_color ?? '',
                'interior_color' => $auction->vehicle->interior_color ?? '',
                'license_status' => $auction->vehicle->license_status ?? '',
                'description' => $auction->vehicle->description ?? '',
                'internal_features' => $auction->vehicle->internal_features ?? [],
                'external_features' => $auction->vehicle->external_features ?? [],
                'technical_features' => $auction->vehicle->technical_features ?? [],
                'brand_logo' => $auction->vehicle?->brand_logo,
                'start_price' => (float) $auction->start_price,
                'currency' => $auction->currency ?? $auction->vehicle?->currency ?? 'LYD',
                'current_bid' => $currentBid,
                'step_value' => $step,
                'deposit_amount' => (float) ($auction->deposit_amount ?? 5000),
                'status' => $auction->status,
                'server_now' => Carbon::now()->toIso8601String(),
                'server_now_ms' => Carbon::now()->getTimestampMs(),
                'remaining_seconds' => $auction->ends_at ? max(0, (int) Carbon::now()->diffInSeconds(Carbon::parse($auction->ends_at), false)) : 0,
                'starts_in_seconds' => $auction->starts_at ? max(0, (int) Carbon::now()->diffInSeconds(Carbon::parse($auction->starts_at), false)) : 0,
                'starts_at' => $auction->starts_at ? Carbon::parse($auction->starts_at)->toIso8601String() : null,
                'ends_at' => $auction->ends_at ? Carbon::parse($auction->ends_at)->toIso8601String() : null,
                'images' => $auction->vehicle ? $auction->vehicle->image_urls : [],
                'image_urls' => $auction->vehicle ? $auction->vehicle->image_urls : [],
                'vehicle' => $auction->vehicle,
                'advertiser' => [
                    'id' => $auction->seller?->id,
                    'name' => $sellerInfo['name'] ?? $auction->seller?->name ?? 'البائع',
                    'phone' => $sellerInfo['phone'] ?? $auction->seller?->phone ?? '',
                    'avatar' => $auction->seller?->avatar,
                ],
                'buyer_commission' => (float) ($auction->buyer_commission ?? 1.0),
                'seller_commission' => (float) ($auction->seller_commission ?? 2.0),
                'bids_count' => $auction->bids()->count(),
                'quick_bid_steps' => [
                    ['title' => '+' . number_format($step, 0) . ' د.ل', 'amount' => $currentBid + $step],
                    ['title' => '+' . number_format($step * 2, 0) . ' د.ل', 'amount' => $currentBid + ($step * 2)],
                    ['title' => '+' . number_format($step * 5, 0) . ' د.ل', 'amount' => $currentBid + ($step * 5)],
                ],
            ],
            'bids' => $bids,
            'highest_bid' => $highestBid ? (float) $highestBid->amount : $currentBid,
            'is_user_winning' => $highestBid && $currentUser ? ($highestBid->user_id === $currentUser->id) : false,
        ]);
    }

    /**
     * سداد وحجز مبلغ التأمين لدخول المزاد من المحفظة الفعلية
     */
    public function payDeposit(Request $request, $id)
    {
        $user = $request->user();
        $auction = Auction::findOrFail($id);

        if ($auction->status !== 'live' && $auction->status !== 'upcoming') {
            return response()->json(['status' => 'error', 'message' => 'لا يمكن سداد تأمين لمزاد منتهي'], 422);
        }

        try {
            $auction->loadMissing('vehicle');
            $this->auctionService->holdDeposit($user, $auction);
            $wallet = $user->wallet()->first();

            // إرسال إشعار فوري لصاحب المزاد والمشاركين بانضمام مشارك جديد
            $carTitle = $auction->vehicle?->ad_title ?: trim(($auction->vehicle?->make ?? '') . ' ' . ($auction->vehicle?->model ?? ''));
            $sellerId = $auction->seller_id ?? $auction->vehicle?->user_id;
            $participantIds = WalletTransaction::where('reference_id', 'auction_' . $auction->id)
                ->where('type', 'hold')
                ->join('wallets', 'wallet_transactions.wallet_id', '=', 'wallets.id')
                ->pluck('wallets.user_id')
                ->push($sellerId)
                ->filter()
                ->unique()
                ->reject(fn ($uid) => (int) $uid === (int) $user->id);

            foreach ($participantIds as $targetUserId) {
                AppNotification::create([
                    'user_id' => $targetUserId,
                    'title' => '🔥 مشارك جديد انضم للمزاد!',
                    'body' => "قام {$user->name} بسداد التأمين والانضمام للمنافسة في مزاد {$carTitle}.",
                    'type' => 'auction_joined',
                    'sound' => 'notification_chime',
                    'action_url' => "/auctions/{$auction->id}/live",
                    'data' => ['auction_id' => $auction->id, 'joined_user_id' => $user->id],
                ]);
            }

            return response()->json([
                'status' => 'success',
                'message' => 'تم حجز مبلغ التأمين بنجاح وتفعيل رخصة المزايدة المباشرة',
                'is_deposit_paid' => true,
                'user_role' => 'active_bidder',
                'wallet' => $wallet ? [
                    'available_balance' => (float) $wallet->available_balance,
                    'held_balance' => (float) $wallet->held_balance,
                ] : null,
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'status' => 'error',
                'message' => $e->getMessage(),
            ], 422);
        }
    }

    /**
     * تقديم عرض مزايدة مع التحقق من التأمين والقفل الذري لمنع التزامن
     */
    public function placeBid(Request $request, $id)
    {
        $request->validate([
            'amount' => 'required|numeric|min:1',
        ]);

        $user = $request->user();
        $lock = Cache::lock("auction_bid_{$id}", 3);

        if (! $lock->get()) {
            return response()->json([
                'status' => 'error',
                'message' => 'يتم الآن معالجة مزايدة أخرى على نفس السيارة، يرجى المحاولة بعد لحظة.',
            ], 429);
        }

        try {
            $result = DB::transaction(function () use ($id, $user, $request) {
                $auction = Auction::with('vehicle')->where('id', $id)->lockForUpdate()->firstOrFail();

                $now = Carbon::now();
                if ($auction->status !== 'live' || ($auction->starts_at && $now->lessThan($auction->starts_at))) {
                    throw new \Exception('هذا المزاد غير نشط حالياً.');
                }
                if ($auction->ends_at && $now->greaterThan($auction->ends_at)) {
                    throw new \Exception('هذا المزاد منتهي بالفعل ولا يمكن المزايدة عليه.');
                }

                // منع البائع من المزايدة على سيارته
                $sellerId = $auction->seller_id ?? $auction->vehicle?->user_id;
                if ($sellerId && $sellerId === $user->id) {
                    throw new \Exception('لا يمكنك المزايدة على سيارتك المعروضة للبيع.');
                }

                $currentHighest = (float) ($auction->current_bid ?? $auction->start_price);
                $step = max(1.0, (float) ($auction->step_value ?? 2500));
                $minAcceptable = $auction->bids()->exists() ? ($currentHighest + $step) : $currentHighest;

                if ((float) $request->amount < $minAcceptable) {
                    throw new \Exception('عذراً، الحد الأدنى المقبول للمزايدة الآن هو: ' . number_format($minAcceptable, 0) . ' د.ل');
                }

                // التحقق من حجز التأمين من المحفظة عبر AuctionService
                if ((float) $auction->deposit_amount > 0) {
                    $this->auctionService->holdDeposit($user, $auction);
                }

                $previousTopBid = $auction->bids()->orderByDesc('amount')->first();

                $bid = Bid::create([
                    'auction_id' => $auction->id,
                    'user_id' => $user->id,
                    'amount' => $request->amount,
                ]);

                // قاعدة Anti-Sniping القابلة للتخصيص من الإعدادات: تمديد تلقائي بعد آخر مزايدة
                $snipingSeconds = max(30, (int) \App\Models\AppSetting::getValue('auction_sniping_seconds', '120'));
                $endsAt = Carbon::parse($auction->ends_at);
                $secondsRemaining = $now->diffInSeconds($endsAt, false);
                if ($secondsRemaining > 0 && $secondsRemaining < $snipingSeconds) {
                    $endsAt = $now->copy()->addSeconds($snipingSeconds);
                }

                $auction->update([
                    'current_bid' => $request->amount,
                    'ends_at' => $endsAt,
                ]);

                try {
                    event(new \App\Events\BidPlaced($auction, $bid));
                } catch (\Throwable $e) {
                    // عدم إيقاف المزايدة إذا كان بث WebSocket غير مفعل محلياً
                }

                return ['bid' => $bid, 'auction' => $auction, 'previous_top_user_id' => $previousTopBid?->user_id];
            });

            // إشعار فوري لمن تم تجاوز عرضهم + إشعار لصاحب المزاد
            $carTitle = $result['auction']->vehicle?->ad_title ?: 'سيارة المزاد';
            $formattedBid = number_format((float) $result['bid']->amount, 0);
            $prevUserId = $result['previous_top_user_id'];
            if ($prevUserId && (int) $prevUserId !== (int) $user->id) {
                AppNotification::create([
                    'user_id' => $prevUserId,
                    'title' => '⚡ تم تجاوز عرضك في المزاد!',
                    'body' => "تقدم {$user->name} بمزايدة أعلى بقيمة {$formattedBid} د.ل على {$carTitle}. عد للغرفة للمنافسة!",
                    'type' => 'auction_outbid',
                    'sound' => 'auction_bell',
                    'action_url' => "/auctions/{$result['auction']->id}/live",
                    'data' => ['auction_id' => $result['auction']->id],
                ]);
            }
            $sellerId = $result['auction']->seller_id ?? $result['auction']->vehicle?->user_id;
            if ($sellerId && (int) $sellerId !== (int) $user->id) {
                AppNotification::create([
                    'user_id' => $sellerId,
                    'title' => '💰 مزايدة جديدة على سيارتك!',
                    'body' => "قدم {$user->name} سومة جديدة بقيمة {$formattedBid} د.ل على {$carTitle}.",
                    'type' => 'auction_bid',
                    'sound' => 'auction_bell',
                    'action_url' => "/auctions/{$result['auction']->id}/live",
                    'data' => ['auction_id' => $result['auction']->id],
                ]);
            }

            return response()->json([
                'status' => 'success',
                'message' => 'تم تقديم عرضك بنجاح وحفظه في قاعدة البيانات! أنت الآن متصدر المزاد 🏆',
                'bid' => [
                    'id' => $result['bid']->id,
                    'name' => $user->name,
                    'amount' => (float) $result['bid']->amount,
                    'time' => 'الآن',
                    'is_top' => true,
                    'is_me' => true,
                    'avatar' => $user->avatar,
                ],
                'current_bid' => (float) $result['auction']->current_bid,
                'ends_at' => $result['auction']->ends_at->toIso8601String(),
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'status' => 'error',
                'error' => $e->getMessage(),
                'message' => $e->getMessage(),
            ], 422);
        } finally {
            optional($lock)->release();
        }
    }

    /**
     * إنشاء مزاد جديد مع التحقق الكامل من المدخلات والصور
     */
    public function store(Request $request)
    {
        $user = $request->user();

        $validated = $request->validate([
            'ad_title' => 'nullable|string|max:255',
            'make' => 'required|string|max:100',
            'model' => 'required|string|max:100',
            'year' => 'required|integer|min:1950|max:' . (date('Y') + 2),
            'start_price' => 'required|numeric|min:100',
            'step_value' => 'nullable|numeric|min:50',
            'deposit_amount' => 'nullable|numeric|min:0',
            'deposit' => 'nullable|numeric|min:0',
            'buyer_commission' => 'nullable|numeric|min:0|max:20',
            'seller_commission' => 'nullable|numeric|min:0|max:20',
            'starts_at' => 'nullable|date',
            'ends_at' => 'nullable|date',
            'mileage' => 'nullable|numeric|min:0',
            'description' => 'nullable|string|max:5000',
            'city' => 'nullable|string|max:100',
            'country' => 'nullable|string|max:100',
            'neighborhood' => 'nullable|string|max:100',
            'condition' => 'nullable|string|max:50',
            'transmission' => 'nullable|string|max:50',
            'fuel_type' => 'nullable|string|max:50',
            'body_type' => 'nullable|string|max:50',
            'main_category' => 'nullable|string|max:100',
            'sub_category' => 'nullable|string|max:100',
            'exterior_color' => 'nullable|string|max:50',
            'interior_color' => 'nullable|string|max:50',
            'engine_capacity' => 'nullable|string|max:50',
            'license_status' => 'nullable|string|max:100',
            'regional_specs' => 'nullable|string|max:100',
            'internal_features' => 'nullable|array',
            'internal_features.*' => 'string|max:100',
            'external_features' => 'nullable|array',
            'external_features.*' => 'string|max:100',
            'technical_features' => 'nullable|array',
            'technical_features.*' => 'string|max:100',
            'advertiser_info' => 'nullable|array',
            'allow_similar_ads' => 'nullable|boolean',
            'images' => 'nullable|array|max:15',
            'images.*' => 'string|max:2048',
        ]);

        $defaultCat = Category::first();
        $categoryId = $request->category_id ?? ($defaultCat ? $defaultCat->id : 1);

        $quotaCheck = app(\App\Services\SubscriptionQuotaService::class)->canCreateAuction($user);
        if (! $quotaCheck['allowed']) {
            return response()->json([
                'status' => 'error',
                'message' => $quotaCheck['message'],
                'quota_exceeded' => true,
            ], 403);
        }

        $startsAt = $request->filled('starts_at') ? Carbon::parse($request->starts_at) : Carbon::now();
        $endsAt = $request->filled('ends_at') ? Carbon::parse($request->ends_at) : $startsAt->copy()->addHours(6);
        if ($endsAt->lessThanOrEqualTo($startsAt)) {
            $endsAt = $startsAt->copy()->addHours(6);
        }

        $isAdmin = $user->account_type === 'admin';
        $status = $isAdmin ? ($startsAt->isFuture() ? 'upcoming' : 'live') : 'pending';
        $vehicleStatus = $isAdmin ? 'approved' : 'pending';

        $vehicle = Vehicle::create([
            'category_id' => $categoryId,
            'user_id' => $user->id,
            'ad_title' => $validated['ad_title'] ?? ($validated['make'] . ' ' . $validated['model'] . ' ' . $validated['year']),
            'make' => $validated['make'],
            'model' => $validated['model'],
            'year' => $validated['year'],
            'price' => $validated['start_price'],
            'mileage' => $validated['mileage'] ?? 0,
            'description' => $validated['description'] ?? '',
            'status' => $vehicleStatus,
            'is_auction' => true,
            'is_for_rent' => false,
            'country' => $validated['country'] ?? 'ليبيا',
            'city' => $validated['city'] ?? 'طرابلس',
            'neighborhood' => $validated['neighborhood'] ?? ($validated['city'] ?? 'طرابلس'),
            'condition' => $validated['condition'] ?? 'مستعمل',
            'transmission' => $validated['transmission'] ?? 'أوتوماتيك',
            'fuel_type' => $validated['fuel_type'] ?? 'بنزين',
            'body_type' => $validated['body_type'] ?? 'سيدان',
            'main_category' => $validated['main_category'] ?? null,
            'sub_category' => $validated['sub_category'] ?? null,
            'exterior_color' => $validated['exterior_color'] ?? null,
            'interior_color' => $validated['interior_color'] ?? null,
            'engine_capacity' => $validated['engine_capacity'] ?? null,
            'license_status' => $validated['license_status'] ?? null,
            'regional_specs' => $validated['regional_specs'] ?? null,
            'internal_features' => $validated['internal_features'] ?? [],
            'external_features' => $validated['external_features'] ?? [],
            'technical_features' => $validated['technical_features'] ?? [],
            'allow_similar_ads' => $validated['allow_similar_ads'] ?? true,
            'advertiser_info' => is_array($validated['advertiser_info'] ?? null)
                ? $validated['advertiser_info']
                : [
                    'name' => $request->advertiser_name ?? $user->name,
                    'phone' => $request->advertiser_phone ?? ($user->phone ?? ''),
                ],
            'images' => $validated['images'] ?? [],
        ]);

        $auction = Auction::create([
            'vehicle_id' => $vehicle->id,
            'seller_id' => $user->id,
            'status' => $status,
            'start_price' => $validated['start_price'],
            'currency' => $request->input('currency', 'LYD'),
            'current_bid' => $validated['start_price'],
            'step_value' => $validated['step_value'] ?? 500,
            'deposit_amount' => $request->deposit_amount ?? $request->deposit ?? $request->insurance_deposit ?? 5000,
            'buyer_commission' => $validated['buyer_commission'] ?? 1.0,
            'seller_commission' => $validated['seller_commission'] ?? 2.0,
            'starts_at' => $startsAt,
            'ends_at' => $endsAt,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => $isAdmin
                ? 'تم إضافة المزاد بنجاح ويظهر الآن في قائمة المزادات!'
                : 'تم إرسال طلب المزاد بنجاح! سيتم نشره وتفعيله فور مراجعة الإدارة.',
            'auction' => $auction,
            'vehicle' => $vehicle,
        ], 201);
    }

    /**
     * إنهاء المزاد وترسيته بأمان (متاح لصاحب المزاد أو الأدمن فقط مع تسوية المحافظ)
     */
    public function endAuction(Request $request, $id)
    {
        $user = $request->user();
        $auction = Auction::with(['vehicle', 'bids.user'])->findOrFail($id);

        $sellerId = $auction->seller_id ?? $auction->vehicle?->user_id;
        if ($user->account_type !== 'admin' && $sellerId !== $user->id) {
            return response()->json([
                'status' => 'error',
                'message' => 'غير مصرح لك بإنهاء هذا المزاد',
            ], 403);
        }

        $closed = $this->auctionService->closeAuction($auction);
        if (! $closed) {
            return response()->json([
                'status' => 'error',
                'message' => 'هذا المزاد منتهي أو ملغي بالفعل',
            ], 422);
        }

        $auction->refresh()->load(['winner:id,name,phone,avatar', 'vehicle']);

        if ($auction->winner_id) {
            $carTitle = $auction->vehicle?->ad_title ?: 'السيارة';
            AppNotification::create([
                'user_id' => $auction->winner_id,
                'title' => '🏆 تهانينا! فزت بالمزاد',
                'body' => "تمت ترسية مزاد {$carTitle} لصالحك بقيمة " . number_format((float) $auction->current_bid, 0) . ' د.ل.',
                'type' => 'auction_won',
                'sound' => 'cash_register',
                'action_url' => "/auctions/{$auction->id}/live",
                'data' => ['auction_id' => $auction->id],
            ]);
        }

        return response()->json([
            'status' => 'success',
            'message' => 'تم إنهاء المزاد بنجاح وترسية البيع وتسوية تأمينات المحافظ!',
            'auction' => $auction,
            'winner' => $auction->winner,
        ]);
    }

    /**
     * استرجاع مزادات المستخدم (كبائع وكمزايد) بدون استعلامات N+1
     */
    public function myAuctions(Request $request)
    {
        Cache::remember('auctions_lazy_sync', 2, fn () => $this->auctionService->syncAuctionStatuses());

        $user = $request->user();
        $brandsMap = Cache::remember('brands_icon_map', 3600, fn () => Brand::pluck('icon', 'name')->toArray());

        // 1. مزادات أنشأها المستخدم
        $listedAuctions = Auction::with([
            'vehicle',
            'winner:id,name,phone,avatar',
            'bids' => fn ($q) => $q->with('user:id,name,phone,avatar')->latest('amount')->take(1),
        ])
            ->withCount('bids')
            ->where('seller_id', $user->id)
            ->latest()
            ->paginate(20);

        $listedAuctions->getCollection()->transform(function ($auction) use ($brandsMap) {
            $now = Carbon::now();
            $highestBid = $auction->bids->first();
            if ($auction->vehicle && isset($brandsMap[$auction->vehicle->make])) {
                $auction->vehicle->brand_logo = url($brandsMap[$auction->vehicle->make]);
            }
            $auction->server_now = $now->toIso8601String();
            $auction->server_now_ms = $now->getTimestampMs();
            $auction->remaining_seconds = $auction->ends_at ? max(0, (int) $now->diffInSeconds(Carbon::parse($auction->ends_at), false)) : 0;
            $auction->starts_in_seconds = $auction->starts_at ? max(0, (int) $now->diffInSeconds(Carbon::parse($auction->starts_at), false)) : 0;
            $auction->highest_bid = $highestBid ? (float) $highestBid->amount : (float) ($auction->current_bid ?? $auction->start_price);
            $auction->top_bidder = $highestBid && $highestBid->user ? [
                'id' => $highestBid->user->id,
                'name' => $highestBid->user->name,
                'phone' => $highestBid->user->phone ?? '',
                'avatar' => $highestBid->user->avatar,
            ] : null;
            $auction->bids_count = (int) ($auction->bids_count ?? 0);
            return $auction;
        });

        // 2. مزادات شارك بها المستخدم كمزايد
        $userMaxBids = Bid::where('user_id', $user->id)
            ->select('auction_id', DB::raw('MAX(amount) as max_bid'))
            ->groupBy('auction_id')
            ->pluck('max_bid', 'auction_id');

        $biddedAuctions = Auction::with([
            'vehicle',
            'winner:id,name,phone,avatar',
            'bids' => fn ($q) => $q->with('user:id,name,phone,avatar')->latest('amount')->take(1),
        ])
            ->withCount('bids')
            ->whereIn('id', $userMaxBids->keys())
            ->latest()
            ->paginate(20);

        $biddedAuctions->getCollection()->transform(function ($auction) use ($user, $brandsMap, $userMaxBids) {
            $now = Carbon::now();
            $highestBid = $auction->bids->first();
            if ($auction->vehicle && isset($brandsMap[$auction->vehicle->make])) {
                $auction->vehicle->brand_logo = url($brandsMap[$auction->vehicle->make]);
            }
            $auction->server_now = $now->toIso8601String();
            $auction->server_now_ms = $now->getTimestampMs();
            $auction->remaining_seconds = $auction->ends_at ? max(0, (int) $now->diffInSeconds(Carbon::parse($auction->ends_at), false)) : 0;
            $auction->starts_in_seconds = $auction->starts_at ? max(0, (int) $now->diffInSeconds(Carbon::parse($auction->starts_at), false)) : 0;
            $auction->my_highest_bid = (float) ($userMaxBids[$auction->id] ?? 0);
            $auction->current_highest_bid = $highestBid ? (float) $highestBid->amount : (float) ($auction->current_bid ?? $auction->start_price);
            $auction->is_winner = ($auction->status === 'completed' && $auction->winner_id === $user->id);
            $auction->is_top = ($highestBid && $highestBid->user_id === $user->id);
            $auction->bids_count = (int) ($auction->bids_count ?? 0);
            return $auction;
        });

        return response()->json([
            'status' => 'success',
            'data' => [
                'listed_auctions' => $listedAuctions->items(),
                'bidded_auctions' => $biddedAuctions->items(),
                'won_auctions' => $biddedAuctions->getCollection()->where('is_winner', true)->values(),
            ],
        ]);
    }
}
