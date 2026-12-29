<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Cache;

class Country extends Model
{
    use HasFactory;

    protected $fillable = [
        'name_ar',
        'name_en',
        'code',
        'flag',
        'currency_code',
        'currency_symbol',
        'dial_code',
        'is_active',
        'sort_order',
    ];

    protected $casts = [
        'is_active' => 'boolean',
        'sort_order' => 'integer',
    ];

    protected static function booted(): void
    {
        static::saved(fn () => self::flushCaches());
        static::deleted(fn () => self::flushCaches());
    }

    public static function flushCaches(): void
    {
        Cache::forget('meta_countries');
        Cache::forget('meta_cities');
    }

    public function cities()
    {
        return $this->hasMany(City::class);
    }
}
