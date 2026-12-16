<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CarOffer extends Model
{
    use HasFactory;

    protected $fillable = [
        'car_request_id',
        'user_id',
        'user_name',
        'user_phone',
        'price',
        'year',
        'mileage',
        'description',
        'images',
        'status',
    ];

    protected $casts = [
        'price' => 'double',
        'year' => 'integer',
        'images' => 'array',
    ];

    public function carRequest()
    {
        return $this->belongsTo(CarRequest::class);
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function messages()
    {
        return $this->hasMany(CarOfferMessage::class);
    }
}
