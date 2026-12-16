<?php

namespace App\Filament\Resources\Auctions\RelationManagers;

use Filament\Resources\RelationManagers\RelationManager;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class BidsRelationManager extends RelationManager
{
    protected static string $relationship = 'bids';
    protected static ?string $title = 'سجل المزايدات والسومات الحية';

    public function table(Table $table): Table
    {
        return $table
            ->recordTitleAttribute('amount')
            ->columns([
                ImageColumn::make('user.avatar')
                    ->label('الصورة')
                    ->circular(),
                TextColumn::make('user.name')
                    ->label('المزايد')
                    ->weight('bold'),
                TextColumn::make('user.phone')
                    ->label('الهاتف'),
                TextColumn::make('amount')
                    ->label('قيمة السومة')
                    ->money('lyd')
                    ->color('success')
                    ->weight('bold')
                    ->sortable(),
                TextColumn::make('created_at')
                    ->label('الوقت')
                    ->dateTime('Y-m-d H:i:s')
                    ->sortable(),
            ])
            ->defaultSort('amount', 'desc');
    }
}
