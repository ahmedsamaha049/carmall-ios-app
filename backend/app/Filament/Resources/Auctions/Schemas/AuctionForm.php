<?php

namespace App\Filament\Resources\Auctions\Schemas;

use App\Models\Vehicle;
use Filament\Forms\Components\DateTimePicker;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Schemas\Components\Grid;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class AuctionForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('تفاصيل المزاد والمركبة')
                    ->schema([
                        Select::make('vehicle_id')
                            ->label('المركبة المعروضة للمزاد')
                            ->relationship('vehicle', 'ad_title')
                            ->getOptionLabelFromRecordUsing(fn (Vehicle $record) => $record->ad_title ?: "{$record->make} {$record->model} {$record->year}")
                            ->searchable()
                            ->preload()
                            ->required(),

                        Grid::make(2)->schema([
                            Select::make('seller_id')
                                ->label('البائع / صاحب المزاد')
                                ->relationship('seller', 'name')
                                ->searchable()
                                ->nullable(),

                            Select::make('status')
                                ->label('حالة المزاد')
                                ->options([
                                    'pending' => '⏳ بانتظار موافقة الإدارة',
                                    'upcoming' => '🟡 قادم قريباً',
                                    'live' => '🟢 نشط الآن (مباشر)',
                                    'completed' => '🔴 منتهي',
                                    'cancelled' => '⚪ ملغي',
                                    'rejected' => '❌ مرفوض',
                                ])
                                ->default('upcoming')
                                ->required(),
                        ]),

                        Grid::make(2)->schema([
                            DateTimePicker::make('starts_at')
                                ->label('تاريخ ووقت بدء المزاد')
                                ->required(),
                            DateTimePicker::make('ends_at')
                                ->label('تاريخ ووقت نهاية المزاد')
                                ->required(),
                        ]),
                    ]),

                Section::make('التسعير والمزايدة')
                    ->schema([
                        Grid::make(3)->schema([
                            TextInput::make('start_price')
                                ->label('السعر الافتتاحي')
                                ->numeric()
                                ->prefix('LYD')
                                ->required(),

                            TextInput::make('current_bid')
                                ->label('أعلى مزايدة حالية')
                                ->numeric()
                                ->prefix('LYD'),

                            TextInput::make('step_value')
                                ->label('الحد الأدنى للزيادة (Step)')
                                ->numeric()
                                ->default(1000)
                                ->prefix('LYD')
                                ->required(),
                        ]),

                        Grid::make(3)->schema([
                            TextInput::make('deposit_amount')
                                ->label('مبلغ التأمين المطلوب للدخول')
                                ->numeric()
                                ->default(5000)
                                ->prefix('LYD')
                                ->required(),

                            TextInput::make('buyer_commission')
                                ->label('عمولة المشتري %')
                                ->numeric()
                                ->default(1.0)
                                ->suffix('%')
                                ->helperText('الافتراضي 1% من قيمة الترسية للمشتري')
                                ->required(),

                            TextInput::make('seller_commission')
                                ->label('عمولة البائع %')
                                ->numeric()
                                ->default(2.0)
                                ->suffix('%')
                                ->helperText('الافتراضي 2% من قيمة الترسية للبائع')
                                ->required(),
                        ]),

                        Select::make('winner_id')
                            ->label('الفائز بالمزاد (عند الانتهاء)')
                            ->relationship('winner', 'name')
                            ->searchable()
                            ->nullable(),
                    ]),
            ]);
    }
}
