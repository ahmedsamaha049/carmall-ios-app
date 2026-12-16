<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CarOfferMessage extends Model
{
    use HasFactory;

    protected $fillable = [
        'car_offer_id',
        'sender_id',
        'sender_name',
        'message',
        'is_from_requester',
    ];

    protected $casts = [
        'is_from_requester' => 'boolean',
    ];

    public function offer()
    {
        return $this->belongsTo(CarOffer::class, 'car_offer_id');
    }

    public function sender()
    {
        return $this->belongsTo(User::class, 'sender_id');
    }
}
