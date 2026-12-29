<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Brand;
use App\Models\Category;
use App\Models\Favorite;
use App\Models\Vehicle;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

class VehicleController extends Controller
{
    public function index(Request $request)
    {
        $query = Vehicle::query();

        if ($request->filled('type')) {
            $type = strtolower($request->type);
            if ($type === 'auction' || $type === 'مزاد') {
                $query->where('is_auction', true);
            } elseif ($type === 'rental' || $type === 'إيجار' || $type === 'ايجار') {
                $query->where('is_for_rent', true)->where('is_auction', false);
            } elseif ($type === 'sale' || $type === 'بيع' || $type === 'للبيع') {
                $query->where('is_auction', false)->where('is_for_rent', false);
            }
        } else {
            // افتراضياً في قوائم البيع العامة: استبعاد سيارات الإيجار والمزادات لمنع التداخل
            $query->where('is_for_rent', false)->where('is_auction', false);
        }

        if ($request->filled('make') || $request->filled('brand')) {
            $brand = $request->make ?? $request->brand;
            $query->where('make', 'like', "%$brand%");
        }

        if ($request->filled('model')) {
            $query->where('model', 'like', "%{$request->model}%");
        }

        if ($request->filled('city') || $request->filled('country') || $request->filled('location')) {
            $loc = $request->city ?? $request->country ?? $request->location;
            $query->where(function ($q) use ($loc) {
                $q->where('city', 'like', "%$loc%")
                  ->orWhere('country', 'like', "%$loc%")
                  ->orWhere('neighborhood', 'like', "%$loc%");
            });
        }

        if ($request->filled('condition')) {
            $query->where('condition', $request->condition);
        }

        if ($request->filled('min_price')) {
            $query->where('price', '>=', (float) $request->min_price);
        }
        if ($request->filled('max_price')) {
            $query->where('price', '<=', (float) $request->max_price);
        }

        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('ad_title', 'like', "%$search%")
                  ->orWhere('make', 'like', "%$search%")
                  ->orWhere('model', 'like', "%$search%")
                  ->orWhere('description', 'like', "%$search%");
            });
        }

        $user = $request->user('sanctum');
        if (! $request->filled('all_statuses') || ! ($user && $user->account_type === 'admin')) {
            $query->whereIn('status', ['available', 'approved']);
        }
        if ($user) {
            $blockedIds = \App\Models\BlockedUser::where('user_id', $user->id)->pluck('blocked_user_id');
            if ($blockedIds->isNotEmpty()) {
                $query->whereNotIn('user_id', $blockedIds);
            }
        }

        if ($request->filled('lat') && $request->filled('lng')) {
            $lat = (float) $request->lat;
            $lng = (float) $request->lng;
            $query->selectRaw('vehicles.*, (6371 * acos(cos(radians(?)) * cos(radians(latitude)) * cos(radians(longitude) - radians(?)) + sin(radians(?)) * sin(radians(latitude)))) AS distance', [$lat, $lng, $lat])
                  ->orderByRaw('distance IS NULL, distance ASC')
                  ->orderBy('id', 'desc');
        } elseif ($request->filled('user_city') || $request->filled('city')) {
            $uCity = $request->user_city ?? $request->city;
            $query->orderByDesc('is_featured')->orderByRaw('(city = ?) DESC', [$uCity])->latest();
        } else {
            $query->orderByDesc('is_featured')->latest();
        }

        $vehicles = $query->paginate((int) $request->get('per_page', 20));
        $brandsMap = Cache::remember('brands_icon_map', 3600, fn () => Brand::pluck('icon', 'name')->toArray());

        $vehicles->getCollection()->transform(function ($vehicle) use ($brandsMap) {
            $vehicle->brand_logo = isset($brandsMap[$vehicle->make]) ? url($brandsMap[$vehicle->make]) : null;
            return $vehicle;
        });

        return response()->json($vehicles);
    }

    public function myVehicles(Request $request)
    {
        $user = $request->user();
        $brandsMap = Cache::remember('brands_icon_map', 3600, fn () => Brand::pluck('icon', 'name')->toArray());

        $vehicles = Vehicle::where('user_id', $user->id)
            ->latest()
            ->paginate((int) $request->get('per_page', 20));

        $vehicles->getCollection()->transform(function ($vehicle) use ($brandsMap) {
            $vehicle->brand_logo = isset($brandsMap[$vehicle->make]) ? url($brandsMap[$vehicle->make]) : null;
            return $vehicle;
        });

        return response()->json([
            'status' => 'success',
            'data' => $vehicles->items(),
            'current_page' => $vehicles->currentPage(),
            'last_page' => $vehicles->lastPage(),
            'total' => $vehicles->total(),
        ]);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'ad_title' => 'required|string|max:255',
            'make' => 'required|string|max:100',
            'model' => 'required|string|max:100',
            'year' => 'required|integer|min:1950|max:' . (date('Y') + 2),
            'price' => 'nullable|numeric|min:0',
            'currency' => 'nullable|string|in:LYD,USD,EUR',
            'daily_rent_price' => 'nullable|numeric|min:0',
            'is_for_rent' => 'nullable|boolean',
            'is_auction' => 'nullable|boolean',
            'country' => 'nullable|string|max:100',
            'city' => 'nullable|string|max:100',
            'latitude' => 'nullable|numeric',
            'longitude' => 'nullable|numeric',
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
        $validated['currency'] = $validated['currency'] ?? 'LYD';
        $validated['is_featured'] = $quotaCheck['auto_feature'];
        if (! empty($validated['is_for_rent'])) {
            $validated['is_auction'] = false;
        }
        $isAdmin = $user->account_type === 'admin';
        $validated['status'] = $isAdmin ? 'available' : 'pending';

        if ($request->filled('main_category')) {
            $validated['main_category'] = $request->main_category;
        }
        if ($request->filled('sub_category')) {
            $validated['sub_category'] = $request->sub_category;
            $foundCat = Category::where('name', $request->sub_category)->first();
            if ($foundCat) {
                $validated['category_id'] = $foundCat->id;
            }
        }

        if (empty($validated['category_id'])) {
            $defaultCat = Category::first();
            $validated['category_id'] = $request->category_id ?? ($defaultCat ? $defaultCat->id : 1);
        }

        if (empty($validated['price']) && ! empty($validated['daily_rent_price'])) {
            $validated['price'] = $validated['daily_rent_price'];
        }

        $vehicle = Vehicle::create($validated);

        return response()->json([
            'status' => 'success',
            'message' => $isAdmin
                ? 'تم نشر الإعلان بنجاح'
                : 'تم استلام إعلانك بنجاح! وهو الآن قيد مراجعة الإدارة وسيُعرض فور اعتماده.',
            'data' => $vehicle,
        ], 201);
    }

    public function show(Request $request, $id)
    {
        $vehicle = Vehicle::with(['user:id,name,phone,avatar', 'showroom:id,name,logo'])->find($id);

        if (! $vehicle) {
            return response()->json(['status' => 'error', 'message' => 'المركبة غير موجودة'], 404);
        }

        $brandsMap = Cache::remember('brands_icon_map', 3600, fn () => Brand::pluck('icon', 'name')->toArray());
        $vehicle->brand_logo = isset($brandsMap[$vehicle->make]) ? url($brandsMap[$vehicle->make]) : null;

        $user = $request->user('sanctum');
        $vehicle->is_favorite = $user
            ? Favorite::where('user_id', $user->id)->where('vehicle_id', $vehicle->id)->exists()
            : false;

        $similar = Vehicle::where('make', $vehicle->make)
            ->where('id', '!=', $vehicle->id)
            ->whereIn('status', ['available', 'approved'])
            ->take(4)
            ->get();

        return response()->json([
            'vehicle' => $vehicle,
            'similar' => $similar,
        ]);
    }

    public function update(Request $request, $id)
    {
        $vehicle = Vehicle::findOrFail($id);
        $user = $request->user();

        if ($user->account_type !== 'admin' && $vehicle->user_id !== $user->id) {
            return response()->json(['status' => 'error', 'message' => 'غير مصرح لك بتعديل هذا الإعلان'], 403);
        }

        $validated = $request->validate([
            'ad_title' => 'sometimes|string|max:255',
            'make' => 'sometimes|string|max:100',
            'model' => 'sometimes|string|max:100',
            'year' => 'sometimes|integer|min:1950|max:' . (date('Y') + 2),
            'price' => 'sometimes|numeric|min:0',
            'currency' => 'sometimes|string|in:LYD,USD,EUR',
            'daily_rent_price' => 'sometimes|nullable|numeric|min:0',
            'status' => 'sometimes|string|in:available,sold,rented',
            'description' => 'sometimes|nullable|string|max:5000',
            'city' => 'sometimes|nullable|string|max:100',
            'country' => 'sometimes|nullable|string|max:100',
            'neighborhood' => 'sometimes|nullable|string|max:100',
            'condition' => 'sometimes|nullable|string|max:50',
            'body_type' => 'sometimes|nullable|string|max:50',
            'transmission' => 'sometimes|nullable|string|max:50',
            'fuel_type' => 'sometimes|nullable|string|max:50',
            'exterior_color' => 'sometimes|nullable|string|max:50',
            'interior_color' => 'sometimes|nullable|string|max:50',
            'engine_capacity' => 'sometimes|nullable|string|max:50',
            'license_status' => 'sometimes|nullable|string|max:100',
            'regional_specs' => 'sometimes|nullable|string|max:100',
            'mileage' => 'sometimes|nullable|numeric|min:0',
            'images' => 'sometimes|nullable|array|max:15',
            'images.*' => 'string|max:2048',
            'advertiser_info' => 'sometimes|nullable|array',
            'internal_features' => 'sometimes|nullable|array',
            'external_features' => 'sometimes|nullable|array',
            'technical_features' => 'sometimes|nullable|array',
            'allow_similar_ads' => 'sometimes|boolean',
        ]);

        $vehicle->update($validated);

        return response()->json([
            'status' => 'success',
            'message' => 'تم تحديث الإعلان بنجاح',
            'data' => $vehicle,
        ]);
    }

    public function destroy(Request $request, $id)
    {
        $vehicle = Vehicle::findOrFail($id);
        $user = $request->user();

        if ($user->account_type !== 'admin' && $vehicle->user_id !== $user->id) {
            return response()->json(['status' => 'error', 'message' => 'غير مصرح لك بحذف هذا الإعلان'], 403);
        }

        $vehicle->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'تم حذف الإعلان بنجاح من قاعدة البيانات',
        ]);
    }
}
