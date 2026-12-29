<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AppSetting;
use App\Models\Brand;
use App\Models\Category;
use App\Models\City;
use App\Models\Country;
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

    public function getCountries()
    {
        $countries = Cache::remember('meta_countries', 3600, fn () => Country::where('is_active', true)
            ->orderBy('sort_order', 'asc')
            ->with(['cities' => fn ($q) => $q->where('is_active', true)->orderBy('name', 'asc')])
            ->get());

        return response()->json($countries);
    }

    public function getCities(Request $request)
    {
        if ($request->filled('country_id') || $request->filled('country_code')) {
            $query = City::where('is_active', true)->orderBy('name', 'asc');
            if ($request->filled('country_id')) {
                $query->where('country_id', (int) $request->country_id);
            } elseif ($request->filled('country_code')) {
                $countryId = Country::where('code', strtoupper($request->country_code))->value('id');
                if ($countryId) {
                    $query->where('country_id', $countryId);
                }
            }
            return response()->json($query->get());
        }

        $cities = Cache::remember('meta_cities', 3600, fn () => City::where('is_active', true)->orderBy('name', 'asc')->get());
        return response()->json($cities);
    }

    public function getSettings()
    {
        return response()->json([
            'status' => 'success',
            'support_phone' => AppSetting::getValue('support_phone', '+218 91-4126646'),
            'support_whatsapp' => AppSetting::getValue('support_whatsapp', '+218914126646'),
            'bank_name' => AppSetting::getValue('bank_name', 'مصرف الوحدة'),
            'bank_account_number' => AppSetting::getValue('bank_account_number', '106005329590011'),
            'bank_iban' => AppSetting::getValue('bank_iban', 'LY37005106106005329590011'),
            'auction_sniping_seconds' => (int) AppSetting::getValue('auction_sniping_seconds', '120'),
            'android_store_url' => AppSetting::getValue('android_store_url', 'https://play.google.com/store/apps/details?id=com.samaha.carmall'),
            'ios_store_url' => AppSetting::getValue('ios_store_url', 'https://apps.apple.com/search?term=CarMall'),
            'currencies' => [
                ['code' => 'LYD', 'symbol' => 'د.ل', 'name_ar' => 'دينار ليبي', 'is_default' => true],
                ['code' => 'USD', 'symbol' => '$', 'name_ar' => 'دولار أمريكي', 'is_default' => false],
                ['code' => 'EUR', 'symbol' => '€', 'name_ar' => 'يورو', 'is_default' => false],
            ],
            'server_timezone' => config('app.timezone', 'Africa/Tripoli'),
            'server_now' => now()->toIso8601String(),
        ]);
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
