<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Wallet;
use App\Models\WalletDepositRequest;
use App\Models\WalletTransaction;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class WalletController extends Controller
{
    public function show(Request $request)
    {
        $user = $request->user();
        $wallet = Wallet::firstOrCreate(
            ['user_id' => $user->id],
            ['available_balance' => 0, 'held_balance' => 0]
        );

        $transactions = WalletTransaction::where('wallet_id', $wallet->id)
            ->latest()
            ->take(50)
            ->get();

        $depositRequests = WalletDepositRequest::where('user_id', $user->id)
            ->latest()
            ->take(20)
            ->get();

        return response()->json([
            'status' => 'success',
            'wallet' => [
                'id' => $wallet->id,
                'available_balance' => (float) $wallet->available_balance,
                'held_balance' => (float) $wallet->held_balance,
                'total_balance' => (float) ($wallet->available_balance + $wallet->held_balance),
            ],
            'transactions' => $transactions,
            'deposit_requests' => $depositRequests,
        ]);
    }

    public function requestDeposit(Request $request)
    {
        $validated = $request->validate([
            'amount' => 'required|numeric|min:50|max:500000',
            'payment_method' => 'nullable|string|max:100',
            'reference_number' => 'required_without:receipt_image|nullable|string|max:150',
            'receipt_image' => 'nullable|image|mimes:jpeg,png,jpg,webp,heic,heif|max:5120',
            'notes' => 'nullable|string|max:500',
        ]);

        $receiptPath = null;
        if ($request->hasFile('receipt_image')) {
            $receiptPath = $request->file('receipt_image')->store('wallet-receipts', 'uploads');
        }

        $req = WalletDepositRequest::create([
            'user_id' => $request->user()->id,
            'amount' => (float) $validated['amount'],
            'payment_method' => $validated['payment_method'] ?? 'مصرف الوحدة - تحويل بنكي',
            'reference_number' => $validated['reference_number'] ?? ('WAHDA-' . time()),
            'receipt_image' => $receiptPath,
            'notes' => $validated['notes'] ?? null,
            'status' => 'pending',
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'تم إرسال طلب تغذية المحفظة وإيصال التحويل بنجاح! سيتم مراجعته وإضافة الرصيد من الإدارة.',
            'data' => $req->fresh(),
        ], 201);
    }

    public function deposit(Request $request)
    {
        $validated = $request->validate([
            'amount' => 'required|numeric|min:10|max:500000',
            'method' => 'nullable|string|max:100',
            'reference' => 'nullable|string|max:100',
        ]);

        $user = $request->user();
        $amount = (float) $validated['amount'];

        $result = DB::transaction(function () use ($user, $amount, $validated) {
            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->first();
            if (! $wallet) {
                $wallet = Wallet::create([
                    'user_id' => $user->id,
                    'available_balance' => 0,
                    'held_balance' => 0,
                ]);
            }

            $wallet->available_balance += $amount;
            $wallet->save();

            $method = $validated['method'] ?? 'إيداع بنكي / محفظة';
            $tx = WalletTransaction::create([
                'wallet_id' => $wallet->id,
                'type' => 'deposit',
                'amount' => $amount,
                'reference_id' => $validated['reference'] ?? ('dep_' . time()),
                'description' => "إيداع رصيد ($method)",
            ]);

            return ['wallet' => $wallet, 'transaction' => $tx];
        });

        return response()->json([
            'status' => 'success',
            'message' => 'تم شحن المحفظة بنجاح وتحديث رصيدك المتاح',
            'wallet' => [
                'available_balance' => (float) $result['wallet']->available_balance,
                'held_balance' => (float) $result['wallet']->held_balance,
            ],
            'transaction' => $result['transaction'],
        ]);
    }

    public function withdraw(Request $request)
    {
        $validated = $request->validate([
            'amount' => 'required|numeric|min:10|max:500000',
            'bank_account' => 'nullable|string|max:150',
        ]);

        $user = $request->user();
        $amount = (float) $validated['amount'];

        try {
            $result = DB::transaction(function () use ($user, $amount, $validated) {
                $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->firstOrFail();

                if ($wallet->available_balance < $amount) {
                    throw new \Exception('الرصيد المتاح غير كافٍ لإتمام طلب السحب');
                }

                $wallet->available_balance -= $amount;
                $wallet->save();

                $tx = WalletTransaction::create([
                    'wallet_id' => $wallet->id,
                    'type' => 'withdraw',
                    'amount' => -$amount,
                    'reference_id' => 'wd_' . time(),
                    'description' => 'سحب رصيد إلى الحساب البنكي' . (!empty($validated['bank_account']) ? " ({$validated['bank_account']})" : ''),
                ]);

                return ['wallet' => $wallet, 'transaction' => $tx];
            });

            return response()->json([
                'status' => 'success',
                'message' => 'تم تنفيذ طلب السحب وتحديث الرصيد بنجاح',
                'wallet' => [
                    'available_balance' => (float) $result['wallet']->available_balance,
                    'held_balance' => (float) $result['wallet']->held_balance,
                ],
                'transaction' => $result['transaction'],
            ]);
        } catch (\Exception $e) {
            return response()->json(['status' => 'error', 'message' => $e->getMessage()], 422);
        }
    }
}
