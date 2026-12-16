<?php

namespace App\Filament\Resources\Notifications\Tables;

use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\DeleteAction;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class NotificationsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('title')
                    ->label('عنوان الإشعار')
                    ->searchable()
                    ->weight('bold'),

                TextColumn::make('body')
                    ->label('نص الرسالة')
                    ->limit(50),

                TextColumn::make('type')
                    ->label('النوع')
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'broadcast' => 'info',
                        'auction_outbid', 'auction_started' => 'warning',
                        'wallet' => 'success',
                        default => 'gray',
                    })
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'broadcast' => '📢 عام للجميع',
                        'auction_outbid' => '🔨 مزايدة أعلى',
                        'auction_started' => '⚡ انطلاق مزاد',
                        'rental' => '🔑 تأجير',
                        'wallet' => '💳 محفظة',
                        default => 'نظام',
                    }),

                TextColumn::make('user.name')
                    ->label('المستلم')
                    ->default('الجميع (Broadcast)')
                    ->badge(),

                TextColumn::make('sound')
                    ->label('النغمة')
                    ->badge()
                    ->color('gray'),

                TextColumn::make('created_at')
                    ->label('وقت الإرسال')
                    ->dateTime('Y-m-d H:i')
                    ->sortable(),
            ])
            ->defaultSort('created_at', 'desc')
            ->recordActions([
                DeleteAction::make()->label('حذف'),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make()->label('حذف المحدد'),
                ]),
            ]);
    }
}
