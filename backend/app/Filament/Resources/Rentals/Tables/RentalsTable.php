<?php

namespace App\Filament\Resources\Rentals\Tables;

use App\Models\AppNotification;
use App\Models\Rental;
use Filament\Actions\Action;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Notifications\Notification;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class RentalsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                ImageColumn::make('vehicle.images')
                    ->label('الصورة')
                    ->disk('uploads')
                    ->circular()
                    ->stacked()
                    ->limit(1),

                TextColumn::make('vehicle.ad_title')
                    ->label('السيارة')
                    ->searchable()
                    ->sortable()
                    ->weight('bold')
                    ->limit(35),

                TextColumn::make('user.name')
                    ->label('المستأجر')
                    ->searchable()
                    ->sortable(),

                TextColumn::make('user.phone')
                    ->label('الهاتف')
                    ->searchable()
                    ->placeholder('—'),

                TextColumn::make('start_date')
                    ->label('من تاريخ')
                    ->date('Y-m-d')
                    ->sortable(),

                TextColumn::make('end_date')
                    ->label('إلى تاريخ')
                    ->date('Y-m-d')
                    ->sortable(),

                TextColumn::make('total_price')
                    ->label('الإجمالي')
                    ->money('LYD')
                    ->sortable()
                    ->weight('bold')
                    ->color('success'),

                TextColumn::make('status')
                    ->label('الحالة')
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'active' => 'success',
                        'pending' => 'warning',
                        'completed' => 'info',
                        'cancelled' => 'danger',
                        default => 'gray',
                    })
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'active' => 'نشط',
                        'pending' => 'قيد الانتظار',
                        'completed' => 'مكتمل',
                        'cancelled' => 'ملغي',
                        default => $state,
                    }),
            ])
            ->filters([
                SelectFilter::make('status')
                    ->label('حالة الحجز')
                    ->options([
                        'pending' => 'قيد الانتظار',
                        'active' => 'نشط',
                        'completed' => 'مكتمل',
                        'cancelled' => 'ملغي',
                    ]),
            ])
            ->recordActions([
                Action::make('activateRental')
                    ->label('تأكيد')
                    ->icon('heroicon-o-check')
                    ->color('success')
                    ->visible(fn (Rental $record): bool => $record->status === 'pending')
                    ->action(function (Rental $record): void {
                        $record->update(['status' => 'active']);
                        $carTitle = $record->vehicle?->ad_title ?: 'السيارة';
                        AppNotification::create([
                            'user_id' => $record->user_id,
                            'title' => '✅ تم تأكيد حجز الإيجار',
                            'body' => "تم تأكيد طلب استئجار {$carTitle} للفترة من {$record->start_date?->format('Y-m-d')} إلى {$record->end_date?->format('Y-m-d')}.",
                            'type' => 'rental_confirmed',
                            'sound' => 'cash_register',
                            'data' => ['rental_id' => $record->id, 'vehicle_id' => $record->vehicle_id],
                        ]);
                        Notification::make()->title('تم تأكيد حجز الإيجار وإرسال إشعار للمستأجر')->success()->send();
                    }),
                Action::make('completeRental')
                    ->label('إكمال')
                    ->icon('heroicon-o-flag')
                    ->color('info')
                    ->visible(fn (Rental $record): bool => $record->status === 'active')
                    ->action(function (Rental $record): void {
                        $record->update(['status' => 'completed']);
                        $carTitle = $record->vehicle?->ad_title ?: 'السيارة';
                        AppNotification::create([
                            'user_id' => $record->user_id,
                            'title' => '🏁 تم إكمال رحلة الإيجار',
                            'body' => "شكراً لاستخدامك CarMall! تم إغلاق وتسليم حجز {$carTitle} بنجاح.",
                            'type' => 'rental_completed',
                            'sound' => 'notification_chime',
                            'data' => ['rental_id' => $record->id, 'vehicle_id' => $record->vehicle_id],
                        ]);
                        Notification::make()->title('تم إكمال وتسليم الإيجار وإشعار المستأجر')->success()->send();
                    }),
                Action::make('cancelRental')
                    ->label('إلغاء')
                    ->icon('heroicon-o-x-mark')
                    ->color('danger')
                    ->requiresConfirmation()
                    ->visible(fn (Rental $record): bool => in_array($record->status, ['pending', 'active'], true))
                    ->action(function (Rental $record): void {
                        $record->update(['status' => 'cancelled']);
                        $carTitle = $record->vehicle?->ad_title ?: 'السيارة';
                        AppNotification::create([
                            'user_id' => $record->user_id,
                            'title' => '⚠️ تم إلغاء حجز الإيجار',
                            'body' => "تم إلغاء طلب استئجار {$carTitle}. للاستفسار يرجى التواصل مع الدعم الفني.",
                            'type' => 'rental_cancelled',
                            'sound' => 'alert_horn',
                            'data' => ['rental_id' => $record->id, 'vehicle_id' => $record->vehicle_id],
                        ]);
                        Notification::make()->title('تم إلغاء الحجز وإشعار المستأجر')->warning()->send();
                    }),
                EditAction::make(),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ]);
    }
}
