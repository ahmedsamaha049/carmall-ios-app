<?php

namespace App\Filament\Resources\Auctions\Tables;

use App\Filament\Resources\Vehicles\VehicleResource;
use App\Models\AppNotification;
use App\Models\Auction;
use App\Services\AuctionService;
use Carbon\Carbon;
use Filament\Actions\Action;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Textarea;
use Filament\Notifications\Notification;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class AuctionsTable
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
                    ->label('المركبة')
                    ->searchable()
                    ->sortable()
                    ->weight('bold')
                    ->limit(35),

                TextColumn::make('status')
                    ->label('حالة المزاد')
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'live' => 'success',
                        'upcoming', 'pending' => 'warning',
                        'completed', 'rejected' => 'danger',
                        default => 'gray',
                    })
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'pending' => '⏳ بانتظار الموافقة',
                        'live' => '🟢 نشط الآن',
                        'upcoming' => '🟡 قادم',
                        'completed' => '🔴 منتهي',
                        'cancelled' => '⚪ ملغي',
                        'rejected' => '❌ مرفوض',
                        default => $state,
                    })
                    ->sortable(),

                TextColumn::make('start_price')
                    ->label('السعر الافتتاحي')
                    ->money('LYD')
                    ->sortable(),

                TextColumn::make('current_bid')
                    ->label('أعلى مزايدة')
                    ->money('LYD')
                    ->weight('bold')
                    ->color('success')
                    ->sortable(),

                TextColumn::make('bids_count')
                    ->counts('bids')
                    ->label('عدد العروض')
                    ->badge()
                    ->color('info'),

                TextColumn::make('buyer_commission')
                    ->label('عمولة المشتري')
                    ->suffix('%')
                    ->badge()
                    ->color('warning'),

                TextColumn::make('seller_commission')
                    ->label('عمولة البائع')
                    ->suffix('%')
                    ->badge()
                    ->color('primary'),

                TextColumn::make('starts_at')
                    ->label('يبدأ في')
                    ->dateTime('Y-m-d H:i')
                    ->sortable(),

                TextColumn::make('ends_at')
                    ->label('ينتهي في')
                    ->dateTime('Y-m-d H:i')
                    ->sortable(),

                TextColumn::make('winner.name')
                    ->label('الفائز')
                    ->badge()
                    ->color('success')
                    ->placeholder('لم يحدد بعد'),
            ])
            ->defaultSort('id', 'desc')
            ->filters([
                SelectFilter::make('status')
                    ->label('حالة المزاد')
                    ->options([
                        'pending' => '⏳ بانتظار الموافقة',
                        'live' => '🟢 نشط الآن',
                        'upcoming' => '🟡 قادم',
                        'completed' => '🔴 منتهي',
                        'rejected' => '❌ مرفوض',
                    ]),
            ])
            ->recordActions([
                Action::make('approveAuction')
                    ->label('اعتماد ونشر')
                    ->icon('heroicon-o-check-circle')
                    ->color('success')
                    ->requiresConfirmation()
                    ->visible(fn (Auction $record): bool => in_array($record->status, ['pending', 'rejected'], true))
                    ->action(function (Auction $record): void {
                        $now = Carbon::now();
                        $startsAt = $record->starts_at ? Carbon::parse($record->starts_at) : $now;
                        $endsAt = $record->ends_at ? Carbon::parse($record->ends_at) : $startsAt->copy()->addHours(24);
                        $durationSeconds = max(3600, $startsAt->diffInSeconds($endsAt));

                        // إذا كان موعد البدء المختار فور الموافقة (أو مضى أثناء المراجعة) نحافظ على نفس المدة بدءاً من الآن
                        if ($startsAt->lessThanOrEqualTo($now)) {
                            $startsAt = $now;
                            $endsAt = $now->copy()->addSeconds($durationSeconds);
                            $newStatus = 'live';
                        } else {
                            $newStatus = 'upcoming';
                        }

                        $record->update([
                            'status' => $newStatus,
                            'starts_at' => $startsAt,
                            'ends_at' => $endsAt,
                            'rejection_reason' => null,
                        ]);

                        if ($record->vehicle) {
                            $record->vehicle->update(['status' => 'approved', 'rejection_reason' => null]);
                        }

                        if ($record->seller_id) {
                            AppNotification::create([
                                'user_id' => $record->seller_id,
                                'title' => '✅ تمت الموافقة على مزادك!',
                                'body' => 'تم اعتماد مزادك (' . ($record->vehicle?->ad_title ?? '') . ') ونشره للجمهور بنجاح.',
                                'type' => 'auction_started',
                                'sound' => 'auction_bell',
                                'action_url' => "/auctions/{$record->id}/live",
                                'data' => ['auction_id' => $record->id],
                            ]);
                        }

                        Notification::make()->title('تم اعتماد المزاد ونشره للجمهور بنجاح')->success()->send();
                    }),
                Action::make('rejectAuction')
                    ->label('رفض')
                    ->icon('heroicon-o-no-symbol')
                    ->color('danger')
                    ->form([
                        Textarea::make('rejection_reason')
                            ->label('سبب رفض المزاد')
                            ->required(),
                    ])
                    ->visible(fn (Auction $record): bool => $record->status === 'pending')
                    ->action(function (Auction $record, array $data): void {
                        $reason = $data['rejection_reason'] ?? 'لم يستوفِ شروط المزاد';
                        $record->update(['status' => 'rejected', 'rejection_reason' => $reason]);
                        if ($record->vehicle) {
                            $record->vehicle->update(['status' => 'rejected', 'rejection_reason' => $reason]);
                        }
                        if ($record->seller_id) {
                            AppNotification::create([
                                'user_id' => $record->seller_id,
                                'title' => '❌ تم رفض طلب المزاد',
                                'body' => "لم يتم قبول المزاد: {$reason}",
                                'type' => 'auction_rejected',
                                'sound' => 'alert_horn',
                                'action_url' => '/my-auctions',
                            ]);
                        }
                        Notification::make()->title('تم رفض المزاد وإبلاغ صاحبه')->warning()->send();
                    }),
                Action::make('closeAuction')
                    ->label('ترسية وإنهاء')
                    ->icon('heroicon-o-check-badge')
                    ->color('success')
                    ->requiresConfirmation()
                    ->modalHeading('تأكيد إنهاء وترسية المزاد')
                    ->modalDescription('سيتم تحديد صاحب أعلى عرض كفائز، وخصم تأمينه، وإرجاع مبالغ التأمين المحجوزة لباقي المشاركين فوراً.')
                    ->visible(fn (Auction $record): bool => in_array($record->status, ['live', 'upcoming'], true))
                    ->action(function (Auction $record): void {
                        app(AuctionService::class)->closeAuction($record);
                        Notification::make()
                            ->title('تمت ترسية المزاد وتسوية المحافظ بنجاح')
                            ->success()
                            ->send();
                    }),
                Action::make('cancelAuction')
                    ->label('إلغاء وإرجاع التأمين')
                    ->icon('heroicon-o-x-circle')
                    ->color('danger')
                    ->requiresConfirmation()
                    ->modalHeading('تأكيد إلغاء المزاد')
                    ->modalDescription('سيتم إلغاء المزاد وإرجاع كافة مبالغ التأمين المحجوزة لجميع المشاركين.')
                    ->visible(fn (Auction $record): bool => in_array($record->status, ['live', 'upcoming'], true))
                    ->action(function (Auction $record): void {
                        app(AuctionService::class)->cancelAuction($record);
                        Notification::make()
                            ->title('تم إلغاء المزاد واسترداد جميع التأمينات')
                            ->warning()
                            ->send();
                    }),
                Action::make('editVehicle')
                    ->label('صور ومواصفات السيارة')
                    ->icon('heroicon-o-photo')
                    ->color('info')
                    ->visible(fn (Auction $record): bool => (bool) $record->vehicle_id)
                    ->url(fn (Auction $record): string => VehicleResource::getUrl('edit', ['record' => $record->vehicle_id])),
                EditAction::make(),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ]);
    }
}
