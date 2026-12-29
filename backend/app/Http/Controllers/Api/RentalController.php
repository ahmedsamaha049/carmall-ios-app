<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Brand;
use App\Models\Category;
use App\Models\Rental;
use App\Models\Vehicle;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

class RentalController extends Controller
{
    public function index(Request $request)
    {
        $query = Vehicle::where('is_for_rent', true)
            ->whereIn('status', ['available', 'approved']);

        if ($authUser = $request->user('sanctum')) {
            $blockedIds = \App\Models\BlockedUser::where('user_id', $authUser->id)->pluck('blocked_user_id');
            if ($blockedIds->isNotEmpty()) {
                $query->whereNotIn('user_id', $blockedIds);
            }
        }

        if ($request->filled('make')) {
            $query->where('make', 'like', "%{$request->make}%");
        }
        if ($request->filled('city') || $request->filled('location')) {
            $loc = $request->city ?? $request->location;
            $query->where(function ($q) use ($loc) {
                $q->where('city', 'like', "%$loc%")
                  ->orWhere('country', 'like', "%$loc%")
                  ->orWhere('neighborhood', 'like', "%$loc%");
            });
        }
        if ($request->filled('max_daily_price')) {
            $query->where('daily_rent_price', '<=', (float) $request->max_daily_price);
        }

        // استبعاد السيارات المحجوزة في الفترة الزمنية المختارة
        if ($request->filled('start_date') && $request->filled('end_date')) {
            $start = Carbon::parse($request->start_date)->toDateString();
            $end = Carbon::parse($request->end_date)->toDateString();
            $busyIds = Rental::whereIn('status', ['pending', 'active'])
                ->where('start_date', '<=', $end)
                ->where('end_date', '>=', $start)
                ->pluck('vehicle_id')
                ->unique();
            if ($busyIds->isNotEmpty()) {
                $query->whereNotIn('id', $busyIds);
            }
        }

        $perPage = (int) $request->get('per_page', 20);
        $paginated = $query->latest()->paginate($perPage);

        $brandsMap = Cache::remember('brands_icon_map', 3600, fn () => Brand::pluck('icon', 'name')->toArray());
        $paginated->getCollection()->transform(function ($vehicle) use ($brandsMap) {
            $vehicle->brand_logo = isset($brandsMap[$vehicle->make]) ? url($brandsMap[$vehicle->make]) : null;
            $vehicle->daily_price = (float) ($vehicle->daily_rent_price ?? $vehicle->price);
            $vehicle->weekly_price = round($vehicle->daily_price * 6.5, 2);
            $vehicle->monthly_price = round($vehicle->daily_price * 25, 2);
            return $vehicle;
        });

        return response()->json([
            'status' => 'success',
            'data' => $paginated->items(),
            'current_page' => $paginated->currentPage(),
            'last_page' => $paginated->lastPage(),
            'total' => $paginated->total(),
        ]);
    }

    public function show($id)
    {
        $vehicle = Vehicle::with(['user:id,name,phone,avatar', 'showroom:id,name,logo'])
            ->where('is_for_rent', true)
            ->find($id);

        if (! $vehicle) {
            return response()->json(['status' => 'error', 'message' => 'سيارة الإيجار غير موجودة'], 404);
        }

        $brandsMap = Cache::remember('brands_icon_map', 3600, fn () => Brand::pluck('icon', 'name')->toArray());
        $vehicle->brand_logo = isset($brandsMap[$vehicle->make]) ? url($brandsMap[$vehicle->make]) : null;
        $vehicle->daily_price = (float) ($vehicle->daily_rent_price ?? $vehicle->price);
        $vehicle->weekly_price = round($vehicle->daily_price * 6.5, 2);
        $vehicle->monthly_price = round($vehicle->daily_price * 25, 2);

        $bookedRanges = Rental::where('vehicle_id', $vehicle->id)
            ->whereIn('status', ['pending', 'active'])
            ->where('end_date', '>=', today())
            ->get(['start_date', 'end_date', 'status']);

        return response()->json([
            'status' => 'success',
            'data' => $vehicle,
            'booked_ranges' => $bookedRanges,
        ]);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'ad_title' => 'required|string|max:255',
            'main_category' => 'nullable|string|max:100',
            'sub_category' => 'nullable|string|max:100',
            'make' => 'required|string|max:100',
            'model' => 'required|string|max:100',
            'year' => 'required|integer|min:1950|max:' . (date('Y') + 2),
            'daily_rent_price' => 'required|numeric|min:1',
            'country' => 'nullable|string|max:100',
            'city' => 'nullable|string|max:100',
            'neighborhood' => 'nullable|string|max:100',
            'condition' => 'nullable|string|max:50',
            'body_type' => 'nullable|string|max:50',
            'transmission' => 'nullable|string|max:50',
            'fuel_type' => 'nullable|string|max:50',
            'exterior_color' => 'nullable|string|max:50',
            'interior_color' => 'nullable|string|max:50',
            'engine_capacity' => 'nullable|string|max:50',
            'license_status' => 'nullable|string|max:100',
            'regional_specs' => 'nullable|string|max:100',
            'mileage' => 'nullable|numeric|min:0',
            'images' => 'nullable|array|max:15',
            'images.*' => 'string|max:2048',
            'description' => 'nullable|string|max:5000',
            'advertiser_info' => 'nullable|array',
            'internal_features' => 'nullable|array',
            'internal_features.*' => 'string|max:100',
            'external_features' => 'nullable|array',
            'external_features.*' => 'string|max:100',
            'technical_features' => 'nullable|array',
            'technical_features.*' => 'string|max:100',
            'allow_similar_ads' => 'nullable|boolean',
        ]);

        $advInfo = is_array($validated['advertiser_info'] ?? null) ? $validated['advertiser_info'] : [];
        if ($request->filled('weekly_price')) {
            $advInfo['weekly_price'] = (float) $request->input('weekly_price');
        }
        if ($request->filled('monthly_price')) {
            $advInfo['monthly_price'] = (float) $request->input('monthly_price');
        }
        $validated['advertiser_info'] = $advInfo;

        $user = $request->user();
        $quotaCheck = app(\App\Services\SubscriptionQuotaService::class)->canCreateAd($user);
        if (! $quotaCheck['allowed']) {
            return response()->json([
                'status' => 'error',
                'message' => $quotaCheck['message'],
                'quota_exceeded' => true,
            ], 403);
        }

        $validated['user_id'] = $user->id;
        $validated['showroom_id'] = $user->showroom?->id;
        $validated['is_featured'] = $quotaCheck['auto_feature'];
        $validated['is_for_rent'] = true;
        $validated['is_auction'] = false;
        $validated['price'] = $validated['daily_rent_price'];
        $isAdmin = $user->account_type === 'admin';
        $validated['status'] = $isAdmin ? 'available' : 'pending';
        $defaultCat = Category::first();
        $validated['category_id'] = $request->category_id ?? ($defaultCat ? $defaultCat->id : 1);

        $vehicle = Vehicle::create($validated);

        return response()->json([
            'status' => 'success',
            'message' => $isAdmin
                ? 'تمت إضافة سيارة الإيجار بنجاح!'
                : 'تم استلام طلب إضافة سيارة الإيجار وهو الآن قيد مراجعة الإدارة وسيُنشر فور اعتماده.',
            'data' => $vehicle,
        ], 201);
    }

    public function book(Request $request)
    {
        $validated = $request->validate([
            'vehicle_id' => 'required|exists:vehicles,id',
            'start_date' => 'required|date|after_or_equal:' . now()->subDay()->toDateString(),
            'end_date' => 'required|date|after_or_equal:start_date',
        ]);

        $vehicle = Vehicle::findOrFail($validated['vehicle_id']);
        if (! $vehicle->is_for_rent || ! in_array($vehicle->status, ['available', 'approved'])) {
            return response()->json(['status' => 'error', 'message' => 'هذه المركبة غير متاحة للإيجار حالياً'], 422);
        }

        // التحقق من عدم تعارض التواريخ مع حجوزات أخرى
        $overlap = Rental::where('vehicle_id', $vehicle->id)
            ->whereIn('status', ['pending', 'active'])
            ->where(function ($q) use ($validated) {
                $q->where('start_date', '<=', $validated['end_date'])
                  ->where('end_date', '>=', $validated['start_date']);
            })
            ->exists();

        if ($overlap) {
            return response()->json([
                'status' => 'error',
                'message' => 'هذه التواريخ محجوزة مسبقاً، يرجى اختيار فترة أخرى',
            ], 422);
        }

        // حساب التكلفة الفعلي على السيرفر مع خصم الأسبوع والشهر
        $days = max(1, Carbon::parse($validated['start_date'])->diffInDays(Carbon::parse($validated['end_date'])) + 1);
        $daily = (float) ($vehicle->daily_rent_price ?? $vehicle->price);
        if ($days >= 30) {
            $serverTotal = round($days * $daily * 0.75, 2);
        } elseif ($days >= 7) {
            $serverTotal = round($days * $daily * 0.90, 2);
        } else {
            $serverTotal = round($days * $daily, 2);
        }

        $rental = Rental::create([
            'vehicle_id' => $vehicle->id,
            'user_id' => $request->user()->id,
            'start_date' => $validated['start_date'],
            'end_date' => $validated['end_date'],
            'total_price' => $serverTotal,
            'status' => 'pending',
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'تم إرسال طلب الحجز بنجاح، سيتم التواصل معك لتأكيد الاستلام',
            'rental' => $rental,
        ], 201);
    }

    public function myRentals(Request $request)
    {
        $user = $request->user();
        $myBookings = Rental::with(['vehicle:id,ad_title,make,model,images,city,daily_rent_price'])
            ->where('user_id', $user->id)
            ->latest()
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => $myBookings,
        ]);
    }
}
