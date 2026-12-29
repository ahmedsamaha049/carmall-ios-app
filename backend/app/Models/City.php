<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

use Illuminate\Support\Facades\Cache;

class City extends Model
{
    use HasFactory;

    protected $fillable = ['country_id', 'name', 'is_active'];

    protected $casts = [
        'is_active' => 'boolean',
    ];

    protected static function booted(): void
    {
        static::saved(fn () => Cache::forget('meta_cities'));
        static::deleted(fn () => Cache::forget('meta_cities'));
        static::saved(fn () => Cache::forget('meta_countries'));
        static::deleted(fn () => Cache::forget('meta_countries'));
    }

    public function country()
    {
        return $this->belongsTo(Country::class);
    }
}
