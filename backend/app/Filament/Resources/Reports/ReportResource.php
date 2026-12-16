<?php

namespace App\Filament\Resources\Reports;

use App\Filament\Resources\Reports\Pages\ListReports;
use App\Models\Report;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\DeleteAction;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class ReportResource extends Resource
{
    protected static ?string $model = Report::class;

    protected static ?string $modelLabel = 'بلاغ محتوى';
    protected static ?string $pluralModelLabel = 'بلاغات الأمان والمحتوى';
    protected static ?string $navigationLabel = 'البلاغات والحظر';
    protected static string|\UnitEnum|null $navigationGroup = 'التواصل والإشعارات';
    protected static ?int $navigationSort = 2;
    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-flag';

    public static function getNavigationBadge(): ?string
    {
        $count = Report::where('status', 'pending')->count();
        return $count > 0 ? (string) $count : null;
    }

    public static function getNavigationBadgeColor(): ?string
    {
        return 'danger';
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('id', 'desc')
            ->columns([
                TextColumn::make('reporter.name')->label('المبلّغ')->searchable()->weight('bold'),
                TextColumn::make('reportedUser.name')->label('المبلّغ عنه')->placeholder('-'),
                TextColumn::make('vehicle.ad_title')->label('الإعلان')->limit(25)->placeholder('-'),
                TextColumn::make('reason')->label('السبب')->badge()->color('danger'),
                TextColumn::make('details')->label('التفاصيل')->limit(40)->placeholder('-'),
                TextColumn::make('status')
                    ->label('الحالة')
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'pending' => 'warning',
                        'reviewed' => 'success',
                        'dismissed' => 'gray',
                        default => 'gray',
                    })
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'pending' => 'بانتظار المراجعة',
                        'reviewed' => 'تم الإجراء',
                        'dismissed' => 'مغلق / تجاهل',
                        default => $state,
                    }),
                TextColumn::make('created_at')->label('التاريخ')->dateTime('Y-m-d H:i')->sortable(),
            ])
            ->filters([
                SelectFilter::make('status')->label('الحالة')->options([
                    'pending' => 'بانتظار المراجعة',
                    'reviewed' => 'تم الإجراء',
                    'dismissed' => 'مغلق',
                ]),
            ])
            ->recordActions([
                Action::make('resolveBan')
                    ->label('حذف الإعلان / حظر')
                    ->icon('heroicon-o-shield-exclamation')
                    ->color('danger')
                    ->requiresConfirmation()
                    ->visible(fn (Report $record): bool => $record->status === 'pending')
                    ->action(function (Report $record): void {
                        if ($record->vehicle) {
                            $record->vehicle->update(['status' => 'rejected', 'rejection_reason' => $record->reason]);
                        }
                        if ($record->reportedUser && $record->reportedUser->account_type !== 'admin') {
                            $record->reportedUser->update(['is_active' => false]);
                        }
                        $record->update(['status' => 'reviewed']);
                        Notification::make()->title('تم اتخاذ الإجراء وإيقاف المحتوى المخالف')->success()->send();
                    }),
                Action::make('dismissReport')
                    ->label('إغلاق')
                    ->icon('heroicon-o-check')
                    ->color('gray')
                    ->visible(fn (Report $record): bool => $record->status === 'pending')
                    ->action(function (Report $record): void {
                        $record->update(['status' => 'dismissed']);
                        Notification::make()->title('تم إغلاق البلاغ')->send();
                    }),
                DeleteAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListReports::route('/'),
        ];
    }
}
