<?php

namespace App\Filament\Resources\Notifications\Schemas;

use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Schemas\Components\Grid;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class NotificationForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('تفاصيل الإشعار وتوجيهه')
                    ->description('إرسال إشعار لمستخدمي تطبيق Carmall مع نغمة تنبيه صوتية')
                    ->schema([
                        Grid::make(2)->schema([
                            TextInput::make('title')
                                ->label('عنوان الإشعار')
                                ->placeholder('مثال: 🚨 بدأ المزاد المباشر الآن!')
                                ->required(),

                            Select::make('type')
                                ->label('نوع الإشعار')
                                ->options([
                                    'broadcast' => '📢 إشعار عام لكافة المستخدمين',
                                    'auction_outbid' => '🔨 مزايدة أعلى (سومات المزاد)',
                                    'auction_started' => '⚡ بدء مزاد حي مباشر',
                                    'rental' => '🔑 حجز وإيجار سيارة',
                                    'wallet' => '💳 حركة محفظة وتأمين',
                                    'system' => '🛡️ تنبيه أمان ونظام',
                                ])
                                ->default('broadcast')
                                ->required(),
                        ]),

                        Textarea::make('body')
                            ->label('نص رسالة الإشعار')
                            ->placeholder('اكتب تفاصيل التنبيه الموجه للمستخدمين...')
                            ->rows(3)
                            ->required(),

                        Grid::make(2)->schema([
                            Select::make('user_id')
                                ->label('المستخدم المستهدف')
                                ->placeholder('اتركه فارغاً لإرساله لكافة المستخدمين (Broadcast)')
                                ->relationship('user', 'name')
                                ->searchable()
                                ->nullable(),

                            Select::make('sound')
                                ->label('النغمة الصوتية للإشعار')
                                ->options([
                                    'notification_chime' => '🔔 نغمة رنين فاخرة (Chime)',
                                    'auction_bell' => '⚡ جرس انطلاق المزاد (Auction Bell)',
                                    'cash_register' => '💰 صوت سداد تأمين (Cash)',
                                    'alert_horn' => '🚨 بوق تنبيهي سريع (Horn)',
                                    'carmall_alert' => '🎵 نغمة كار مول الأساسية',
                                ])
                                ->default('notification_chime')
                                ->required(),
                        ]),

                        TextInput::make('action_url')
                            ->label('رابط التوجيه المباشر في التطبيق (Action URL)')
                            ->placeholder('/auctions/live أو /wallet')
                            ->nullable(),
                    ]),
            ]);
    }
}
