<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CarRequest extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'user_name',
        'user_phone',
        'make',
        'model',
        'year_min',
        'year_max',
        'budget',
        'city',
        'transmission',
        'fuel_type',
        'notes',
        'status',
    ];

    protected $casts = [
        'budget' => 'double',
        'year_min' => 'integer',
        'year_max' => 'integer',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function offers()
    {
        return $this->hasMany(CarOffer::class);
    }
}
