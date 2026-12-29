<?php

namespace App\Filament\Resources\Showrooms\Tables;

use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteAction;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;

class ShowroomsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                ImageColumn::make('logo')
                    ->label('الشعار')
                    ->disk('uploads')
                    ->circular(),
                TextColumn::make('name')
                    ->label('اسم المعرض')
                    ->searchable()
                    ->weight('bold'),
                TextColumn::make('owner.name')
                    ->label('المالك')
                    ->searchable(),
                TextColumn::make('vehicles_count')
                    ->label('المركبات')
                    ->counts('vehicles')
                    ->badge()
                    ->color('info'),
                IconColumn::make('is_active')
                    ->label('نشط')
                    ->boolean(),
                TextColumn::make('created_at')
                    ->label('تاريخ الإنشاء')
                    ->dateTime('Y-m-d')
                    ->sortable(),
            ])
            ->filters([
                TernaryFilter::make('is_active')->label('الحالة (نشط)'),
            ])
            ->recordActions([
                EditAction::make(),
                DeleteAction::make(),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ]);
    }
}
