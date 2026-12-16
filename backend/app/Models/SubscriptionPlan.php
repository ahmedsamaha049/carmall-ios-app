<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;

class SubscriptionPlan extends Model
{
    use HasFactory;

    protected $table = 'subscription_plans';

    protected $fillable = [
        'name_ar',
        'name_en',
        'slug',
        'account_type',
        'price',
        'original_price',
        'duration_days',
        'features',
        'badge_text',
        'icon_name',
        'color_hex',
        'is_active',
        'is_featured',
        'sort_order',
    ];

    protected $casts = [
        'features' => 'array',
        'is_active' => 'boolean',
        'is_featured' => 'boolean',
        'price' => 'float',
        'original_price' => 'float',
        'duration_days' => 'integer',
        'sort_order' => 'integer',
    ];

    public function scopeActive($query)
    {
        return $query->where('is_active', true);
    }

    public function scopeForAccountType($query, $accountType)
    {
        if ($accountType === 'showroom' || $accountType === 'dealer') {
            return $query->whereIn('account_type', ['showroom', 'both']);
        }
        return $query->whereIn('account_type', ['individual', 'both']);
    }
}
