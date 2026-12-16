<?php

namespace App\Filament\Resources\Wallets\RelationManagers;

use Filament\Resources\RelationManagers\RelationManager;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class TransactionsRelationManager extends RelationManager
{
    protected static string $relationship = 'transactions';
    protected static ?string $title = 'سجل الحركات المالية والتأمينات';

    public function table(Table $table): Table
    {
        return $table
            ->recordTitleAttribute('description')
            ->columns([
                TextColumn::make('type')
                    ->label('النوع')
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'deposit', 'unfreeze' => 'success',
                        'hold' => 'warning',
                        'withdraw', 'deduct', 'subscription' => 'danger',
                        default => 'gray',
                    })
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'deposit' => 'إيداع',
                        'withdraw' => 'سحب',
                        'hold' => 'حجز تأمين',
                        'unfreeze' => 'استرداد تأمين',
                        'deduct' => 'خصم فوز',
                        'subscription' => 'اشتراك',
                        default => $state,
                    }),
                TextColumn::make('amount')
                    ->label('المبلغ')
                    ->money('lyd')
                    ->weight('bold')
                    ->sortable(),
                TextColumn::make('reference_id')
                    ->label('المرجع')
                    ->placeholder('-'),
                TextColumn::make('description')
                    ->label('الوصف')
                    ->limit(45),
                TextColumn::make('created_at')
                    ->label('التاريخ')
                    ->dateTime('Y-m-d H:i')
                    ->sortable(),
            ])
            ->defaultSort('id', 'desc');
    }
}
