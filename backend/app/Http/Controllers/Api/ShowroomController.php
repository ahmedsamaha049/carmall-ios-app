<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Brand;
use App\Models\Showroom;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

class ShowroomController extends Controller
{
    public function index(Request $request)
    {
        $query = Showroom::with(['owner:id,name,avatar,phone'])
            ->withCount('vehicles')
            ->where('is_active', true);

        if ($request->filled('search')) {
            $s = $request->search;
            $query->where(function ($q) use ($s) {
                $q->where('name', 'like', "%$s%")
                  ->orWhere('description', 'like', "%$s%");
            });
        }

        $showrooms = $query->latest()->paginate((int) $request->get('per_page', 20));

        $showrooms->getCollection()->transform(function ($showroom) {
            return $showroom;
        });

        return response()->json([
            'status' => 'success',
            'data' => $showrooms->items(),
            'current_page' => $showrooms->currentPage(),
            'last_page' => $showrooms->lastPage(),
            'total' => $showrooms->total(),
        ]);
    }

    public function show($id)
    {
        $showroom = Showroom::with([
            'owner:id,name,avatar,phone',
            'vehicles' => fn ($q) => $q->whereIn('status', ['available', 'approved'])->latest()->take(30),
        ])->withCount('vehicles')->find($id);

        if (! $showroom) {
            return response()->json(['status' => 'error', 'message' => 'المعرض غير موجود'], 404);
        }

        $brandsMap = Cache::remember('brands_icon_map', 3600, fn () => Brand::pluck('icon', 'name')->toArray());
        $showroom->vehicles->transform(function ($vehicle) use ($brandsMap) {
            $vehicle->brand_logo = isset($brandsMap[$vehicle->make]) ? url($brandsMap[$vehicle->make]) : null;
            return $vehicle;
        });

        return response()->json([
            'status' => 'success',
            'data' => $showroom,
        ]);
    }

    public function myShowroom(Request $request)
    {
        $user = $request->user();
        $showroom = Showroom::firstOrCreate(
            ['user_id' => $user->id],
            [
                'name' => $user->name,
                'description' => 'معرض معتمد على منصة CarMall',
                'is_active' => true,
            ]
        );

        return response()->json([
            'status' => 'success',
            'data' => $showroom,
        ]);
    }

    public function updateMyShowroom(Request $request)
    {
        $user = $request->user();
        $validated = $request->validate([
            'name' => 'sometimes|string|max:255',
            'description' => 'sometimes|nullable|string|max:2000',
            'logo' => 'sometimes|nullable|image|mimes:jpeg,png,jpg,webp,heic,heif|max:5120',
            'logo_url' => 'sometimes|nullable|string|max:2048',
        ]);

        $showroom = Showroom::firstOrCreate(
            ['user_id' => $user->id],
            [
                'name' => $validated['name'] ?? $user->name,
                'description' => $validated['description'] ?? 'معرض معتمد على منصة CarMall',
                'is_active' => true,
            ]
        );

        if (isset($validated['name'])) {
            $showroom->name = $validated['name'];
        }
        if (array_key_exists('description', $validated)) {
            $showroom->description = $validated['description'];
        }
        if ($request->hasFile('logo')) {
            $path = $request->file('logo')->store('showrooms', 'uploads');
            $showroom->logo = $path;
        } elseif (! empty($validated['logo_url'])) {
            $showroom->logo = $validated['logo_url'];
        }
        $showroom->save();

        return response()->json([
            'status' => 'success',
            'message' => 'تم تحديث بيانات وشعار المعرض بنجاح',
            'data' => $showroom->fresh(),
        ]);
    }
}
