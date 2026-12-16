<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Brand extends Model
{
    use HasFactory;

    protected $fillable = ['name', 'icon', 'sort_order', 'category_type', 'is_active'];

    protected $appends = ['logo_url'];

    public function getLogoUrlAttribute()
    {
        if (!$this->icon) {
            return null;
        }
        if (str_starts_with($this->icon, 'http://') || str_starts_with($this->icon, 'https://')) {
            return $this->icon;
        }
        return url($this->icon);
    }

    public function models()
    {
        return $this->hasMany(VehicleModel::class);
    }
}
