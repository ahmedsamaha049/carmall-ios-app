<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Subscription extends Model
{
    protected $fillable = [
        'showroom_id',
        'plan_name',
        'price',
        'starts_at',
        'ends_at',
        'status',
    ];

    protected $casts = [
        'price' => 'float',
        'starts_at' => 'datetime',
        'ends_at' => 'datetime',
    ];

    public function showroom()
    {
        return $this->belongsTo(Showroom::class);
    }
}
