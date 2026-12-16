<?php

namespace App\Filament\Resources\CarRequests;

use App\Filament\Resources\CarRequests\Pages\ListCarRequests;
use App\Models\CarRequest;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\DeleteAction;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class CarRequestResource extends Resource
{
    protected static ?string $model = CarRequest::class;

    protected static ?string $modelLabel = 'طلب سيارة';
    protected static ?string $pluralModelLabel = 'طلبات السيارات';
    protected static ?string $navigationLabel = 'طلبات السيارات';
    protected static string|\UnitEnum|null $navigationGroup = 'إدارة السيارات والمزادات';
    protected static ?int $navigationSort = 6;
    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-clipboard-document-list';

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('user_name')->label('الطالب')->searchable()->weight('bold'),
                TextColumn::make('user_phone')->label('الهاتف')->searchable(),
                TextColumn::make('make')->label('الماركة')->searchable(),
                TextColumn::make('model')->label('الموديل')->searchable(),
                TextColumn::make('budget')->label('الميزانية')->money('lyd')->color('success'),
                TextColumn::make('city')->label('المدينة'),
                TextColumn::make('offers_count')->label('العروض')->counts('offers')->badge(),
                TextColumn::make('status')->label('الحالة')->badge(),
            ])
            ->recordActions([
                Action::make('closeRequest')
                    ->label('إغلاق الطلب')
                    ->icon('heroicon-o-check')
                    ->color('success')
                    ->visible(fn (CarRequest $record): bool => $record->status !== 'closed')
                    ->action(function (CarRequest $record): void {
                        $record->update(['status' => 'closed']);
                        Notification::make()->title('تم إغلاق طلب السيارة')->success()->send();
                    }),
                DeleteAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListCarRequests::route('/'),
        ];
    }
}
