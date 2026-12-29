<?php

namespace App\Filament\Resources\Vehicles\Tables;

use App\Models\AppNotification;
use App\Models\Vehicle;
use Filament\Actions\Action;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Textarea;
use Filament\Notifications\Notification;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;

class VehiclesTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                ImageColumn::make('images')
                    ->label('الصورة')
                    ->disk('uploads')
                    ->circular()
                    ->stacked()
                    ->limit(1),

                TextColumn::make('ad_title')
                    ->label('عنوان الإعلان')
                    ->searchable()
                    ->sortable()
                    ->weight('bold')
                    ->limit(35),

                TextColumn::make('make')
                    ->label('الماركة')
                    ->sortable()
                    ->searchable()
                    ->badge()
                    ->color('primary'),

                TextColumn::make('model')
                    ->label('الموديل')
                    ->sortable()
                    ->searchable(),

                TextColumn::make('year')
                    ->label('السنة')
                    ->sortable(),

                TextColumn::make('price')
                    ->label('السعر')
                    ->formatStateUsing(fn ($state, Vehicle $record): string => number_format((float) $state, 0) . ' ' . match ($record->currency ?? 'LYD') {
                        'USD' => '$',
                        'EUR' => '€',
                        default => 'د.ل',
                    })
                    ->sortable()
                    ->weight('bold')
                    ->color('success'),

                IconColumn::make('is_auction')
                    ->label('مزاد؟')
                    ->boolean(),

                IconColumn::make('is_for_rent')
                    ->label('إيجار؟')
                    ->boolean(),

                TextColumn::make('status')
                    ->label('الحالة')
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'available', 'approved' => 'success',
                        'sold', 'rejected' => 'danger',
                        'rented' => 'warning',
                        'pending' => 'info',
                        default => 'gray',
                    })
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'available' => 'متاح',
                        'approved' => 'معتمد',
                        'sold' => 'تم البيع',
                        'rented' => 'مؤجرة',
                        'pending' => 'قيد المراجعة',
                        'rejected' => 'مرفوض',
                        default => $state,
                    }),

                TextColumn::make('neighborhood')
                    ->label('الموقع')
                    ->toggleable(isToggledHiddenByDefault: true),

                TextColumn::make('advertiser_info.name')
                    ->label('المعلن')
                    ->placeholder('—')
                    ->toggleable(),

                TextColumn::make('created_at')
                    ->label('تاريخ النشر')
                    ->dateTime('Y-m-d')
                    ->sortable()
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                SelectFilter::make('make')
                    ->label('الماركة')
                    ->options(fn () => \App\Models\Brand::pluck('name', 'name')),

                SelectFilter::make('status')
                    ->label('حالة الإعلان')
                    ->options([
                        'available' => 'متاح',
                        'approved' => 'معتمد',
                        'sold' => 'تم البيع',
                        'rented' => 'مؤجرة',
                        'pending' => 'قيد المراجعة',
                        'rejected' => 'مرفوض',
                    ]),

                TernaryFilter::make('is_auction')
                    ->label('مزاد'),

                TernaryFilter::make('is_for_rent')
                    ->label('إيجار'),
            ])
            ->defaultSort('id', 'desc')
            ->recordActions([
                Action::make('approveVehicle')
                    ->label('اعتماد ونشر')
                    ->icon('heroicon-o-check-circle')
                    ->color('success')
                    ->visible(fn (Vehicle $record): bool => in_array($record->status, ['pending', 'rejected'], true))
                    ->action(function (Vehicle $record): void {
                        $record->update(['status' => 'approved', 'rejection_reason' => null]);
                        if ($record->user_id) {
                            AppNotification::create([
                                'user_id' => $record->user_id,
                                'title' => '✅ تمت الموافقة على إعلانك ونشره!',
                                'body' => "تمت مراجعة واعتماد إعلانك ({$record->ad_title}) وهو متاح الآن لجميع المشترين.",
                                'type' => 'ad_approved',
                                'sound' => 'notification_chime',
                                'action_url' => "/vehicles/{$record->id}",
                            ]);
                        }
                        Notification::make()->title('تم اعتماد الإعلان ونشره وإبلاغ صاحبه')->success()->send();
                    }),
                Action::make('rejectVehicle')
                    ->label('رفض')
                    ->icon('heroicon-o-x-circle')
                    ->color('danger')
                    ->form([
                        Textarea::make('rejection_reason')
                            ->label('سبب الرفض (يصل للمستخدم)')
                            ->placeholder('مثال: الصور غير واضحة أو البيانات ناقصة')
                            ->required(),
                    ])
                    ->visible(fn (Vehicle $record): bool => $record->status !== 'rejected')
                    ->action(function (Vehicle $record, array $data): void {
                        $reason = $data['rejection_reason'] ?? 'لم يستوفِ معايير النشر';
                        $record->update(['status' => 'rejected', 'rejection_reason' => $reason]);
                        if ($record->user_id) {
                            AppNotification::create([
                                'user_id' => $record->user_id,
                                'title' => '❌ لم يتم قبول إعلانك بعد المراجعة',
                                'body' => "إعلان ({$record->ad_title}): {$reason}",
                                'type' => 'ad_rejected',
                                'sound' => 'alert_horn',
                                'action_url' => '/my-ads',
                            ]);
                        }
                        Notification::make()->title('تم رفض الإعلان وإبلاغ المعلن')->warning()->send();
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
