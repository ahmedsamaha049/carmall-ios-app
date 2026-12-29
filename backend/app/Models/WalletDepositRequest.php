<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class WalletDepositRequest extends Model
{
    protected $fillable = [
        'user_id',
        'amount',
        'payment_method',
        'reference_number',
        'receipt_image',
        'notes',
        'status',
        'reviewed_by',
    ];

    protected $casts = [
        'amount' => 'float',
    ];

    protected $appends = ['receipt_image_url'];

    protected static function booted(): void
    {
        static::saved(function (WalletDepositRequest $req): void {
            if ($req->receipt_image) {
                \App\Http\Controllers\Api\MediaController::syncToPublicUploads(
                    Vehicle::normalizeImagePath($req->receipt_image)
                );
            }
        });
    }

    public function setReceiptImageAttribute($value): void
    {
        $this->attributes['receipt_image'] = is_string($value)
            ? Vehicle::normalizeImagePath($value)
            : $value;
    }

    public function getReceiptImageUrlAttribute(): ?string
    {
        $raw = $this->attributes['receipt_image'] ?? null;
        if (! $raw) {
            return null;
        }
        $clean = Vehicle::normalizeImagePath((string) $raw);
        if (! $clean) {
            return null;
        }
        if (str_starts_with($clean, 'http://') || str_starts_with($clean, 'https://')) {
            return $clean;
        }
        return \App\Http\Controllers\Api\MediaController::buildPublicUrl($clean, null);
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function reviewer()
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }
}
