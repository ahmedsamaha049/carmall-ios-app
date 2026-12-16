<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Brand;
use App\Models\Favorite;
use App\Models\Vehicle;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

class FavoriteController extends Controller
{
    public function index(Request $request)
    {
        $favorites = Favorite::with('vehicle')
            ->where('user_id', $request->user()->id)
            ->latest()
            ->get()
            ->filter(fn ($f) => $f->vehicle !== null)
            ->values();

        $brandsMap = Cache::remember('brands_icon_map', 3600, fn () => Brand::pluck('icon', 'name')->toArray());

        $vehicles = $favorites->map(function ($fav) use ($brandsMap) {
            $v = $fav->vehicle;
            $v->brand_logo = isset($brandsMap[$v->make]) ? url($brandsMap[$v->make]) : null;
            return $v;
        });

        return response()->json([
            'status' => 'success',
            'data' => $vehicles,
        ]);
    }

    public function toggle(Request $request)
    {
        $request->validate(['vehicle_id' => 'required|exists:vehicles,id']);
        $userId = $request->user()->id;
        $vehicleId = $request->vehicle_id;

        $existing = Favorite::where('user_id', $userId)->where('vehicle_id', $vehicleId)->first();
        if ($existing) {
            $existing->delete();
            return response()->json([
                'status' => 'success',
                'is_favorite' => false,
                'message' => 'تمت الإزالة من المفضلة',
            ]);
        }

        Favorite::create(['user_id' => $userId, 'vehicle_id' => $vehicleId]);
        return response()->json([
            'status' => 'success',
            'is_favorite' => true,
            'message' => 'تمت الإضافة إلى المفضلة',
        ]);
    }
}
