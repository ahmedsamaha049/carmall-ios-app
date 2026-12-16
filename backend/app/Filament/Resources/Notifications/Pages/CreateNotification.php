<?php

namespace App\Filament\Resources\Notifications\Pages;

use App\Filament\Resources\Notifications\NotificationResource;
use Filament\Resources\Pages\CreateRecord;

class CreateNotification extends CreateRecord
{
    protected static string $resource = NotificationResource::class;

    protected static ?string $title = 'إرسال إشعار فوري لمستخدمي Carmall';

    protected function getRedirectUrl(): string
    {
        return $this->getResource()::getUrl('index');
    }
}
