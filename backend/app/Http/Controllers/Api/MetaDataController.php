<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Brand;
use App\Models\Category;
use App\Models\City;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

class MetaDataController extends Controller
{
    public function getBrands(Request $request)
    {
        $categoryType = $request->get('category_type') ?? $request->get('type') ?? 'all';
        $equipmentType = $request->get('equipment_type') ?? '';
        $cacheKey = "meta_brands_{$categoryType}_{$equipmentType}";

        $data = Cache::remember($cacheKey, 3600, function () use ($categoryType, $equipmentType) {
            $query = Brand::where('is_active', true)
                ->orderBy('sort_order', 'asc')
                ->orderBy('id', 'asc');

            if ($categoryType && $categoryType !== 'all') {
                $query->where(function ($q) use ($categoryType) {
                    $q->where('category_type', $categoryType)
                      ->orWhere('category_type', 'multi');
                });
            }

            $query->with(['models' => function ($q) use ($equipmentType) {
                $q->where('is_active', true);
                if ($equipmentType) {
                    $q->where('equipment_type', $equipmentType);
                }
                $q->orderBy('name', 'asc');
            }]);

            if ($equipmentType) {
                $query->whereHas('models', function ($q) use ($equipmentType) {
                    $q->where('is_active', true)->where('equipment_type', $equipmentType);
                });
            }

            return $query->get();
        });

        return response()->json($data);
    }

    public function getTruckBrands()
    {
        $brands = Cache::remember('meta_truck_brands', 3600, function () {
            return Brand::where('is_active', true)
                ->whereIn('category_type', ['trucks', 'multi'])
                ->orderBy('sort_order', 'asc')
                ->with(['models' => function ($q) {
                    $q->where('is_active', true)->orderBy('name', 'asc');
                }])->get();
        });

        return response()->json($brands);
    }

    public function getHeavyEquipmentBrands(Request $request)
    {
        $equipmentType = $request->get('equipment_type') ?? '';
        $cacheKey = "meta_heavy_brands_{$equipmentType}";

        $data = Cache::remember($cacheKey, 3600, function () use ($equipmentType) {
            $query = Brand::where('is_active', true)
                ->whereIn('category_type', ['heavy_equipment', 'multi'])
                ->orderBy('sort_order', 'asc');

            if ($equipmentType) {
                $query->whereHas('models', function ($q) use ($equipmentType) {
                    $q->where('is_active', true)->where('equipment_type', $equipmentType);
                })->with(['models' => function ($q) use ($equipmentType) {
                    $q->where('is_active', true)
                      ->where('equipment_type', $equipmentType)
                      ->orderBy('name', 'asc');
                }]);
            } else {
                $query->with(['models' => function ($q) {
                    $q->where('is_active', true)->orderBy('name', 'asc');
                }]);
            }

            return $query->get();
        });

        return response()->json($data);
    }

    public function getEquipmentTypes()
    {
        $types = Cache::remember('meta_equipment_types', 3600, fn () => Category::where('type', 'heavy')
            ->whereNotNull('parent_id')
            ->orderBy('id', 'asc')
            ->pluck('name'));

        return response()->json($types);
    }

    public function getTruckTypes()
    {
        $types = Cache::remember('meta_truck_types', 3600, fn () => Category::where('type', 'trucks')
            ->whereNotNull('parent_id')
            ->orderBy('id', 'asc')
            ->pluck('name'));

        return response()->json($types);
    }

    public function getCities()
    {
        $cities = Cache::remember('meta_cities', 3600, fn () => City::where('is_active', true)->get());
        return response()->json($cities);
    }

    public function getCategories()
    {
        $categories = Cache::remember('meta_categories', 3600, fn () => Category::whereNull('parent_id')
            ->with(['children' => function ($q) {
                $q->orderBy('id', 'asc');
            }])
            ->get());

        return response()->json($categories);
    }
}
