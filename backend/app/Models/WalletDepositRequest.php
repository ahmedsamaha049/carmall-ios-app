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
        'notes',
        'status',
        'reviewed_by',
    ];

    protected $casts = [
        'amount' => 'float',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function reviewer()
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }
}
