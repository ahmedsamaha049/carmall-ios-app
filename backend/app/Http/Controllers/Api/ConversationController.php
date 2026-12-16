<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Conversation;
use App\Models\Message;
use App\Models\Vehicle;
use Illuminate\Http\Request;

class ConversationController extends Controller
{
    public function index(Request $request)
    {
        $user = $request->user();
        $conversations = Conversation::with([
            'buyer:id,name,avatar,phone',
            'seller:id,name,avatar,phone',
            'vehicle:id,ad_title,make,model,images,price',
        ])
            ->where(function ($q) use ($user) {
                $q->where('buyer_id', $user->id)
                  ->orWhere('seller_id', $user->id);
            })
            ->orderByDesc('last_message_at')
            ->latest()
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => $conversations,
        ]);
    }

    public function startOrGet(Request $request)
    {
        $request->validate([
            'seller_id' => 'nullable|exists:users,id',
            'vehicle_id' => 'nullable|exists:vehicles,id',
        ]);

        $user = $request->user();
        $sellerId = $request->seller_id;

        if (! $sellerId && $request->filled('vehicle_id')) {
            $vehicle = Vehicle::with('showroom')->find($request->vehicle_id);
            $sellerId = $vehicle?->user_id ?? $vehicle?->showroom?->user_id;
        }

        if (! $sellerId) {
            $sellerId = \App\Models\User::where('id', '!=', $user->id)->value('id') ?? $user->id;
        }

        $conversation = Conversation::firstOrCreate(
            [
                'buyer_id' => $user->id,
                'seller_id' => $sellerId,
                'vehicle_id' => $request->vehicle_id,
            ],
            ['last_message_at' => now()]
        );

        $conversation->load(['buyer:id,name,avatar,phone', 'seller:id,name,avatar,phone', 'vehicle:id,ad_title,make,model,images,price', 'messages.sender:id,name,avatar']);

        return response()->json([
            'status' => 'success',
            'data' => $conversation,
        ]);
    }

    public function messages(Request $request, $id)
    {
        $user = $request->user();
        $conversation = Conversation::findOrFail($id);

        if ($conversation->buyer_id !== $user->id && $conversation->seller_id !== $user->id) {
            return response()->json(['status' => 'error', 'message' => 'غير مصرح بالوصول لهذه المحادثة'], 403);
        }

        $messages = Message::with('sender:id,name,avatar')
            ->where('conversation_id', $conversation->id)
            ->orderBy('created_at', 'asc')
            ->get();

        Message::where('conversation_id', $conversation->id)
            ->where('sender_id', '!=', $user->id)
            ->where('is_read', false)
            ->update(['is_read' => true]);

        return response()->json([
            'status' => 'success',
            'data' => $messages,
        ]);
    }

    public function send(Request $request, $id)
    {
        $request->validate(['body' => 'required|string|max:2000']);
        $user = $request->user();
        $conversation = Conversation::findOrFail($id);

        if ($conversation->buyer_id !== $user->id && $conversation->seller_id !== $user->id) {
            return response()->json(['status' => 'error', 'message' => 'غير مصرح لك بالإرسال في هذه المحادثة'], 403);
        }

        $msg = Message::create([
            'conversation_id' => $conversation->id,
            'sender_id' => $user->id,
            'body' => $request->body,
            'is_read' => false,
        ]);

        $conversation->update(['last_message_at' => now()]);
        $msg->load('sender:id,name,avatar');

        return response()->json([
            'status' => 'success',
            'data' => $msg,
        ], 201);
    }
}
