<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\CarOffer;
use App\Models\CarOfferMessage;
use App\Models\CarRequest;
use Illuminate\Http\Request;

class CarRequestController extends Controller
{
    public function index(Request $request)
    {
        $query = CarRequest::withCount('offers');

        if ($request->filled('make') || $request->filled('brand')) {
            $brand = $request->make ?? $request->brand;
            $query->where('make', 'like', "%$brand%");
        }

        if ($request->filled('city')) {
            $city = $request->city;
            $query->orderByRaw('(city = ?) DESC', [$city]);
        }

        $perPage = (int) $request->get('per_page', 20);
        $paginated = $query->orderBy('created_at', 'desc')->paginate($perPage);

        return response()->json([
            'status' => 'success',
            'data' => $paginated->items(),
            'current_page' => $paginated->currentPage(),
            'last_page' => $paginated->lastPage(),
            'total' => $paginated->total(),
        ]);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'make' => 'required|string|max:100',
            'model' => 'required|string|max:100',
            'year_min' => 'nullable|integer|min:1950',
            'year_max' => 'nullable|integer|max:' . (date('Y') + 2),
            'budget' => 'required|numeric|min:1',
            'city' => 'nullable|string|max:100',
            'transmission' => 'nullable|string|max:50',
            'fuel_type' => 'nullable|string|max:50',
            'notes' => 'nullable|string|max:3000',
        ]);

        $user = $request->user();

        $carRequest = CarRequest::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_phone' => $user->phone,
            'make' => $validated['make'],
            'model' => $validated['model'],
            'year_min' => $validated['year_min'] ?? null,
            'year_max' => $validated['year_max'] ?? null,
            'budget' => $validated['budget'],
            'city' => $validated['city'] ?? 'طرابلس',
            'transmission' => $validated['transmission'] ?? 'أوتوماتيك',
            'fuel_type' => $validated['fuel_type'] ?? 'بنزين',
            'notes' => $validated['notes'] ?? '',
            'status' => 'active',
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'تم نشر طلب السيارة بنجاح لاستقبال عروض البائعين والتجار',
            'data' => $carRequest,
        ], 201);
    }

    public function show($id)
    {
        $carRequest = CarRequest::withCount('offers')->findOrFail($id);

        return response()->json([
            'status' => 'success',
            'data' => $carRequest,
        ]);
    }

    public function getOffers($requestId)
    {
        $offers = CarOffer::with(['user:id,name,avatar,phone'])
            ->where('car_request_id', $requestId)
            ->orderBy('created_at', 'desc')
            ->paginate(20);

        return response()->json([
            'status' => 'success',
            'data' => $offers->items(),
            'current_page' => $offers->currentPage(),
            'last_page' => $offers->lastPage(),
        ]);
    }

    public function storeOffer(Request $request, $requestId)
    {
        $validated = $request->validate([
            'price' => 'required|numeric|min:1',
            'year' => 'nullable|integer|min:1950|max:' . (date('Y') + 2),
            'mileage' => 'nullable|string|max:100',
            'description' => 'required|string|max:3000',
            'images' => 'nullable|array|max:10',
            'images.*' => 'string|max:2048',
        ]);

        $carRequest = CarRequest::findOrFail($requestId);
        $user = $request->user();

        $offer = CarOffer::create([
            'car_request_id' => $carRequest->id,
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_phone' => $user->phone ?? '',
            'price' => $validated['price'],
            'year' => $validated['year'] ?? (int) date('Y'),
            'mileage' => $validated['mileage'] ?? '0 كم',
            'description' => $validated['description'],
            'images' => $validated['images'] ?? [],
            'status' => 'pending',
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'تم إرسال عرضك بنجاح لصاحب الطلب',
            'data' => $offer,
        ], 201);
    }

    public function getMessages(Request $request, $offerId)
    {
        $user = $request->user();
        $offer = CarOffer::with('carRequest')->findOrFail($offerId);

        if ($user->account_type !== 'admin'
            && $offer->user_id !== $user->id
            && $offer->carRequest?->user_id !== $user->id) {
            return response()->json(['status' => 'error', 'message' => 'غير مصرح بالوصول لمحادثة هذا العرض'], 403);
        }

        $messages = CarOfferMessage::where('car_offer_id', $offerId)
            ->orderBy('created_at', 'asc')
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => $messages,
        ]);
    }

    public function sendMessage(Request $request, $offerId)
    {
        $validated = $request->validate([
            'message' => 'required|string|max:2000',
        ]);

        $user = $request->user();
        $offer = CarOffer::with('carRequest')->findOrFail($offerId);

        if ($user->account_type !== 'admin'
            && $offer->user_id !== $user->id
            && $offer->carRequest?->user_id !== $user->id) {
            return response()->json(['status' => 'error', 'message' => 'غير مصرح لك بالإرسال في محادثة هذا العرض'], 403);
        }

        // تحديد المرسل على السيرفر لمنع التزوير
        $isFromRequester = $offer->carRequest && $offer->carRequest->user_id === $user->id;

        $msg = CarOfferMessage::create([
            'car_offer_id' => $offer->id,
            'sender_id' => $user->id,
            'sender_name' => $user->name,
            'message' => $validated['message'],
            'is_from_requester' => $isFromRequester,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'تم إرسال الرسالة بنجاح',
            'data' => $msg,
        ], 201);
    }
}
