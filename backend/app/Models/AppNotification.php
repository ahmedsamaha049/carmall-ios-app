<?php

namespace App\Models;

use App\Services\PushNotificationService;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class AppNotification extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'title',
        'body',
        'type',
        'sound',
        'action_url',
        'data',
        'is_read',
    ];

    protected $casts = [
        'data' => 'array',
        'is_read' => 'boolean',
    ];

    protected static function booted(): void
    {
        static::created(function (AppNotification $notification): void {
            try {
                app(PushNotificationService::class)->dispatchForAppNotification($notification);
            } catch (\Throwable $e) {
                // عدم تعطيل العملية الأساسية في حال تعذر الإرسال
            }
        });
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
