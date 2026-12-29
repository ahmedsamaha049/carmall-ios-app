<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Cache;

class AppSetting extends Model
{
    protected $fillable = ['key', 'value', 'label', 'group'];

    protected static function booted(): void
    {
        static::saved(fn () => self::flushCache());
        static::deleted(fn () => self::flushCache());
    }

    public static function flushCache(): void
    {
        Cache::forget('app_settings_map');
    }

    public static function allMap(): array
    {
        return Cache::remember('app_settings_map', 3600, function () {
            try {
                return static::query()->pluck('value', 'key')->toArray();
            } catch (\Throwable $e) {
                return [];
            }
        });
    }

    public static function getValue(string $key, ?string $default = null): ?string
    {
        $map = static::allMap();
        $val = $map[$key] ?? null;
        return ($val !== null && $val !== '') ? (string) $val : $default;
    }
}
