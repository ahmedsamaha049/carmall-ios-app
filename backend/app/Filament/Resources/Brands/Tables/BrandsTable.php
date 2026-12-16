<?php

namespace App\Filament\Resources\Brands\Tables;

use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class BrandsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->defaultSort('sort_order', 'asc')
            ->columns([
                TextColumn::make('sort_order')
                    ->label('# الترتيب')
                    ->sortable()
                    ->badge()
                    ->color('primary'),
                ImageColumn::make('icon')
                    ->label('الشعار الرسمي')
                    ->state(fn ($record) => $record->icon ? url($record->icon) : null)
                    ->circular(false)
                    ->width(48)
                    ->height(48),
                TextColumn::make('name')
                    ->label('اسم الماركة')
                    ->searchable()
                    ->sortable()
                    ->weight('bold'),
                TextColumn::make('category_type')
                    ->label('القطاع')
                    ->badge()
                    ->formatStateUsing(fn ($state) => match ($state) {
                        'cars' => 'سيارات خاصة',
                        'trucks' => 'شاحنات ونقل',
                        'heavy_equipment' => 'معدات وآلات',
                        'multi' => 'متعدد',
                        default => $state ?? 'سيارات',
                    })
                    ->color(fn ($state) => match ($state) {
                        'cars' => 'success',
                        'trucks' => 'warning',
                        'heavy_equipment' => 'danger',
                        default => 'gray',
                    })
                    ->sortable(),
                TextColumn::make('models_count')
                    ->counts('models')
                    ->label('عدد الموديلات')
                    ->badge()
                    ->color('info')
                    ->sortable(),
                IconColumn::make('is_active')
                    ->label('الحالة')
                    ->boolean(),
                TextColumn::make('created_at')
                    ->label('تاريخ الإضافة')
                    ->dateTime('Y-m-d')
                    ->sortable()
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                SelectFilter::make('category_type')
                    ->label('تصفية حسب القطاع')
                    ->options([
                        'cars' => 'سيارات خاصة',
                        'trucks' => 'شاحنات ونقل',
                        'heavy_equipment' => 'معدات وآلات ثقيلة',
                    ]),
            ])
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
