<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Auction extends Model
{
    protected $fillable = [
        'vehicle_id', 'seller_id', 'start_price', 'currency', 'current_bid', 'step_value', 'deposit_amount',
        'starts_at', 'ends_at', 'status', 'rejection_reason', 'winner_id', 'buyer_commission', 'seller_commission'
    ];

    protected $casts = [
        'starts_at' => 'datetime',
        'ends_at' => 'datetime',
    ];

    protected static function booted(): void
    {
        static::saved(function () {
            \Illuminate\Support\Facades\Cache::forget('auctions_lazy_sync');
        });

        static::deleted(function () {
            \Illuminate\Support\Facades\Cache::forget('auctions_lazy_sync');
        });

        static::updated(function (Auction $auction) {
            if ($auction->wasChanged('status') && in_array($auction->status, ['completed', 'cancelled'], true)) {
                app(\App\Services\AuctionService::class)->settleHeldDeposits(
                    $auction,
                    $auction->status === 'cancelled'
                );
            }
        });
    }

    public function vehicle()
    {
        return $this->belongsTo(Vehicle::class);
    }

    public function seller()
    {
        return $this->belongsTo(User::class, 'seller_id');
    }

    public function winner()
    {
        return $this->belongsTo(User::class, 'winner_id');
    }

    public function bids()
    {
        return $this->hasMany(Bid::class);
    }
}
