<?php

namespace App\Filament\Resources\Rentals\Schemas;

use App\Models\Vehicle;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Schemas\Components\Grid;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class RentalForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('معلومات حجز الإيجار')
                    ->schema([
                        Select::make('vehicle_id')
                            ->label('السيارة المؤجرة')
                            ->relationship('vehicle', 'ad_title', fn ($query) => $query->where('is_for_rent', true))
                            ->getOptionLabelFromRecordUsing(fn (Vehicle $record) => $record->ad_title ?: "{$record->make} {$record->model}")
                            ->searchable()
                            ->preload()
                            ->required(),

                        Select::make('user_id')
                            ->label('المستأجر / العميل')
                            ->relationship('user', 'name')
                            ->searchable()
                            ->required(),

                        Grid::make(2)->schema([
                            DatePicker::make('start_date')
                                ->label('تاريخ الاستلام (البداية)')
                                ->required(),
                            DatePicker::make('end_date')
                                ->label('تاريخ التسليم (النهاية)')
                                ->required(),
                        ]),

                        Grid::make(2)->schema([
                            TextInput::make('total_price')
                                ->label('إجمالي المبلغ')
                                ->numeric()
                                ->prefix('LYD')
                                ->required(),

                            Select::make('status')
                                ->label('حالة الحجز')
                                ->options([
                                    'pending' => 'قيد الانتظار',
                                    'active' => 'نشط (مستلمة)',
                                    'completed' => 'مكتمل (تم التسليم)',
                                    'cancelled' => 'ملغي',
                                ])
                                ->default('pending')
                                ->required(),
                        ]),
                    ]),
            ]);
    }
}
