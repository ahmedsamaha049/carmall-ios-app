<?php

namespace App\Filament\Resources\Subscriptions\Tables;

use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ColorColumn;
use Filament\Tables\Table;

class SubscriptionsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('name_ar')
                    ->label('اسم الباقة')
                    ->searchable()
                    ->sortable()
                    ->weight('bold')
                    ->description(fn ($record) => $record->badge_text),

                TextColumn::make('account_type')
                    ->label('نوع الحساب')
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'individual' => 'info',
                        'showroom' => 'warning',
                        'both' => 'success',
                        default => 'gray',
                    })
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'individual' => 'أفراد (Individual)',
                        'showroom' => 'معارض وشركات (Showroom VIP)',
                        'both' => 'الجميع',
                        default => $state,
                    })
                    ->sortable(),

                TextColumn::make('price')
                    ->label('السعر الحالي')
                    ->money('LYD')
                    ->sortable()
                    ->weight('bold'),

                TextColumn::make('duration_days')
                    ->label('المدة')
                    ->suffix(' يوم')
                    ->sortable(),

                TextColumn::make('max_ads')
                    ->label('حد الإعلانات')
                    ->formatStateUsing(fn ($state): string => (int) $state < 0 ? 'غير محدود' : (string) $state)
                    ->badge()
                    ->color('info'),

                TextColumn::make('max_auctions')
                    ->label('حد المزادات')
                    ->formatStateUsing(fn ($state): string => (int) $state < 0 ? 'غير محدود' : (string) $state)
                    ->badge()
                    ->color('warning'),

                TextColumn::make('max_featured_ads')
                    ->label('المميزة')
                    ->formatStateUsing(fn ($state): string => (int) $state < 0 ? 'الكل مميز' : (string) $state)
                    ->badge()
                    ->color('success'),

                ColorColumn::make('color_hex')
                    ->label('اللون المميز'),

                IconColumn::make('is_active')
                    ->label('مفعلة بالتطبيق')
                    ->boolean()
                    ->sortable(),

                IconColumn::make('is_featured')
                    ->label('مميزة')
                    ->boolean()
                    ->sortable(),

                TextColumn::make('sort_order')
                    ->label('الترتيب')
                    ->sortable(),
            ])
            ->defaultSort('sort_order', 'asc')
            ->recordActions([
                EditAction::make(),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ]);
    }
}
