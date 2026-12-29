<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Vehicle extends Model
{
    protected $fillable = [
        'user_id', 'showroom_id', 'category_id', 'make', 'model', 'year', 'price', 'currency', 
        'mileage', 'condition', 'status', 'description', 'images', 
        'is_for_rent', 'daily_rent_price', 'body_type', 'exterior_color', 
        'interior_color', 'engine_capacity', 'fuel_type', 'transmission', 
        'license_status', 'regional_specs', 'sub_category',
        'internal_features', 'external_features', 'technical_features',
        'is_auction', 'main_category', 'ad_title', 'country', 'neighborhood',
        'city', 'latitude', 'longitude',
        'advertiser_info', 'allow_similar_ads', 'rejection_reason', 'is_featured'
    ];

    protected $casts = [
        'images' => 'array',
        'internal_features' => 'array',
        'external_features' => 'array',
        'technical_features' => 'array',
        'is_for_rent' => 'boolean',
        'is_auction' => 'boolean',
        'is_featured' => 'boolean',
        'advertiser_info' => 'array',
        'allow_similar_ads' => 'boolean',
    ];

    protected $appends = ['image_urls'];

    protected static function booted(): void
    {
        static::saved(function (Vehicle $vehicle): void {
            $imgs = $vehicle->images ?? [];
            if (! is_array($imgs)) {
                return;
            }
            foreach ($imgs as $img) {
                if (is_string($img)) {
                    \App\Http\Controllers\Api\MediaController::syncToPublicUploads(static::normalizeImagePath($img));
                }
            }
        });
    }

    /**
     * توحيد مسار الصورة إلى مسار نسبي نظيف متوافق مع Filament FileUpload (disk: public)
     * مع الحفاظ على الروابط الخارجية (مثل unsplash أو غيرها) كما هي.
     */
    public static function normalizeImagePath(?string $raw): ?string
    {
        if ($raw === null) {
            return null;
        }

        $value = trim(str_replace('\\', '/', $raw));
        if ($value === '') {
            return null;
        }

        // استخراج المسار النسبي من روابط السيرفر المحلي أو الإنتاجي أو /storage/ أو /api/media/file/ أو /api/media-stream?path=
        if (str_contains($value, '/api/media-stream')) {
            $queryStr = parse_url($value, PHP_URL_QUERY);
            if ($queryStr) {
                parse_str($queryStr, $q);
                if (! empty($q['path']) && is_string($q['path'])) {
                    return ltrim(str_replace('\\', '/', $q['path']), '/');
                }
            }
        }
        if (preg_match('#(?:/api/media/file/|/storage/)(.+)$#i', $value, $matches)) {
            return ltrim(explode('?', $matches[1])[0], '/');
        }

        if (str_starts_with($value, 'http://') || str_starts_with($value, 'https://')) {
            return $value;
        }

        if (str_starts_with($value, 'storage/')) {
            return substr($value, strlen('storage/'));
        }

        return ltrim($value, '/');
    }

    public function setImagesAttribute($value): void
    {
        if (is_string($value)) {
            $decoded = json_decode($value, true);
            $items = is_array($decoded) ? $decoded : [$value];
        } elseif (is_array($value)) {
            $items = $value;
        } else {
            $items = [];
        }

        $normalized = [];
        foreach ($items as $item) {
            if (! is_string($item)) {
                continue;
            }
            $clean = static::normalizeImagePath($item);
            if ($clean !== null && ! in_array($clean, $normalized, true)) {
                $normalized[] = $clean;
            }
        }

        $this->attributes['images'] = json_encode(array_values($normalized), JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    }

    public function getImageUrlsAttribute(): array
    {
        if (! array_key_exists('images', $this->attributes)) {
            return [];
        }
        $rawImages = $this->images ?? [];
        if (! is_array($rawImages)) {
            return [];
        }

        $rawUpdatedAt = $this->attributes['updated_at'] ?? null;
        $version = $rawUpdatedAt ? strtotime((string) $rawUpdatedAt) : null;
        $urls = [];
        foreach ($rawImages as $img) {
            if (! is_string($img)) {
                continue;
            }
            $clean = static::normalizeImagePath($img);
            if ($clean === null) {
                continue;
            }
            if (str_starts_with($clean, 'http://') || str_starts_with($clean, 'https://')) {
                $urls[] = $clean;
            } else {
                $urls[] = \App\Http\Controllers\Api\MediaController::buildPublicUrl($clean, $version);
            }
        }

        return $urls;
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function showroom()
    {
        return $this->belongsTo(Showroom::class);
    }

    public function category()
    {
        return $this->belongsTo(Category::class);
    }

    public function auctions()
    {
        return $this->hasMany(Auction::class);
    }

    public function rentals()
    {
        return $this->hasMany(Rental::class);
    }
}
