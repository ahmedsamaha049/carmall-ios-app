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
            if ($showroom->logo && !str_starts_with($showroom->logo, 'http') && !str_starts_with($showroom->logo, 'assets/')) {
                $showroom->logo_url = url('storage/' . ltrim($showroom->logo, '/'));
            } else {
                $showroom->logo_url = $showroom->logo;
            }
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

        if ($showroom->logo && !str_starts_with($showroom->logo, 'http') && !str_starts_with($showroom->logo, 'assets/')) {
            $showroom->logo_url = url('storage/' . ltrim($showroom->logo, '/'));
        } else {
            $showroom->logo_url = $showroom->logo;
        }

        return response()->json([
            'status' => 'success',
            'data' => $showroom,
        ]);
    }
}
