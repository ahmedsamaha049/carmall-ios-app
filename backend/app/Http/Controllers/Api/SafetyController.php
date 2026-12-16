<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BlockedUser;
use App\Models\Report;
use App\Models\User;
use Illuminate\Http\Request;

class SafetyController extends Controller
{
    public function report(Request $request)
    {
        $validated = $request->validate([
            'reported_user_id' => 'nullable|exists:users,id',
            'vehicle_id' => 'nullable|exists:vehicles,id',
            'auction_id' => 'nullable|exists:auctions,id',
            'reason' => 'required|string|max:150',
            'details' => 'nullable|string|max:2000',
        ]);

        $report = Report::create([
            'reporter_id' => $request->user()->id,
            'reported_user_id' => $validated['reported_user_id'] ?? null,
            'vehicle_id' => $validated['vehicle_id'] ?? null,
            'auction_id' => $validated['auction_id'] ?? null,
            'reason' => $validated['reason'],
            'details' => $validated['details'] ?? null,
            'status' => 'pending',
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'تم استلام بلاغك بنجاح وسيتم مراجعته من فريق الأمان خلال 24 ساعة.',
            'data' => $report,
        ], 201);
    }

    public function blockUser(Request $request, $userId)
    {
        $target = User::findOrFail($userId);
        $currentUser = $request->user();

        if ($target->id === $currentUser->id) {
            return response()->json(['status' => 'error', 'message' => 'لا يمكنك حظر نفسك'], 422);
        }

        BlockedUser::firstOrCreate([
            'user_id' => $currentUser->id,
            'blocked_user_id' => $target->id,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'تم حظر المستخدم بنجاح ولن تظهر لك إعلاناته أو رسائله بعد الآن.',
        ]);
    }

    public function unblockUser(Request $request, $userId)
    {
        BlockedUser::where('user_id', $request->user()->id)
            ->where('blocked_user_id', $userId)
            ->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'تم إلغاء حظر المستخدم بنجاح.',
        ]);
    }

    public function blockedUsers(Request $request)
    {
        $blocked = BlockedUser::with('blockedUser:id,name,avatar')
            ->where('user_id', $request->user()->id)
            ->latest()
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => $blocked,
        ]);
    }
}
