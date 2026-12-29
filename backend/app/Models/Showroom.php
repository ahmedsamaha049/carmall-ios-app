<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Showroom extends Model
{
    protected $fillable = [
        'user_id',
        'name',
        'description',
        'logo',
        'is_active',
    ];

    protected $casts = [
        'is_active' => 'boolean',
    ];

    protected $appends = ['logo_url'];

    protected static function booted(): void
    {
        static::saved(function (Showroom $showroom): void {
            if ($showroom->logo) {
                \App\Http\Controllers\Api\MediaController::syncToPublicUploads(
                    Vehicle::normalizeImagePath($showroom->logo)
                );
            }
        });
    }

    public function setLogoAttribute($value): void
    {
        $this->attributes['logo'] = is_string($value)
            ? Vehicle::normalizeImagePath($value)
            : $value;
    }

    public function getLogoUrlAttribute(): ?string
    {
        $rawLogo = $this->attributes['logo'] ?? null;
        if (! $rawLogo) {
            return null;
        }
        $clean = Vehicle::normalizeImagePath((string) $rawLogo);
        if (! $clean) {
            return null;
        }
        if (str_starts_with($clean, 'http://') || str_starts_with($clean, 'https://') || str_starts_with($clean, 'assets/')) {
            return $clean;
        }
        $rawUpdatedAt = $this->attributes['updated_at'] ?? null;
        $version = $rawUpdatedAt ? strtotime((string) $rawUpdatedAt) : null;
        return \App\Http\Controllers\Api\MediaController::buildPublicUrl($clean, $version);
    }

    public function owner()
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function user()
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function vehicles()
    {
        return $this->hasMany(Vehicle::class, 'showroom_id');
    }

    public function subscriptions()
    {
        return $this->hasMany(Subscription::class, 'showroom_id');
    }
}
