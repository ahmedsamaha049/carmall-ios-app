<?php

namespace App\Filament\Resources\VehicleModels\Tables;

use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use App\Models\Category;

class VehicleModelsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('brand.name')
                    ->label('الماركة / الشركة')
                    ->sortable()
                    ->searchable()
                    ->badge()
                    ->color('warning'),
                TextColumn::make('name')
                    ->label('اسم الموديل / الطراز')
                    ->searchable()
                    ->sortable()
                    ->weight('bold'),
                TextColumn::make('equipment_type')
                    ->label('نوع المعدة')
                    ->searchable()
                    ->badge()
                    ->color('danger')
                    ->placeholder('مركبة / شاحنة')
                    ->sortable(),
                IconColumn::make('is_active')
                    ->label('الحالة')
                    ->boolean(),
                TextColumn::make('created_at')
                    ->label('تاريخ الإنشاء')
                    ->dateTime('Y-m-d')
                    ->sortable()
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                SelectFilter::make('brand_id')
                    ->relationship('brand', 'name')
                    ->label('تصفية حسب الماركة')
                    ->searchable()
                    ->preload(),
                SelectFilter::make('equipment_type')
                    ->label('تصفية حسب نوع المعدة')
                    ->options(fn () => Category::where('type', 'heavy')->whereNotNull('parent_id')->pluck('name', 'name')),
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
