<?php

namespace App\Filament\Resources\UserSubscriptions;

use App\Filament\Resources\UserSubscriptions\Pages\ListUserSubscriptions;
use App\Models\AppNotification;
use App\Models\Subscription;
use App\Models\SubscriptionPlan;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\EditAction;
use Filament\Forms\Components\DateTimePicker;
use Filament\Forms\Components\Select;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class UserSubscriptionResource extends Resource
{
    protected static ?string $model = Subscription::class;

    protected static ?string $modelLabel = 'اشتراك عضو';
    protected static ?string $pluralModelLabel = 'اشتراكات الأعضاء النشطة';
    protected static ?string $navigationLabel = 'اشتراكات الأعضاء النشطة';
    protected static string|\UnitEnum|null $navigationGroup = 'المالية والاشتراكات';
    protected static ?int $navigationSort = 2;
    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-check-badge';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Select::make('user_id')
                ->label('المستخدم / العضو')
                ->relationship('user', 'name')
                ->searchable()
                ->preload()
                ->required(),
            Select::make('subscription_plan_id')
                ->label('الباقة')
                ->options(fn () => SubscriptionPlan::pluck('name_ar', 'id')->toArray())
                ->required()
                ->reactive()
                ->afterStateUpdated(function ($state, callable $set) {
                    if ($plan = SubscriptionPlan::find($state)) {
                        $set('plan_name', $plan->name_ar);
                        $set('price', $plan->price);
                        $set('ends_at', now()->addDays($plan->duration_days));
                    }
                }),
            DateTimePicker::make('starts_at')
                ->label('تاريخ البداية')
                ->default(now())
                ->required(),
            DateTimePicker::make('ends_at')
                ->label('تاريخ الانتهاء')
                ->default(now()->addDays(30))
                ->required(),
            Select::make('status')
                ->label('الحالة')
                ->options([
                    'active' => '🟢 نشط',
                    'expired' => '⚪ منتهي',
                    'cancelled' => '🔴 ملغي',
                ])
                ->default('active')
                ->required(),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('user.name')->label('المشترك')->searchable()->weight('bold')->placeholder('معرض'),
                TextColumn::make('showroom.name')->label('المعرض')->searchable()->placeholder('—'),
                TextColumn::make('plan_name')->label('الباقة')->badge()->color('warning'),
                TextColumn::make('price')->label('السعر')->money('LYD'),
                TextColumn::make('starts_at')->label('من')->date('Y-m-d'),
                TextColumn::make('ends_at')->label('إلى')->date('Y-m-d')->sortable(),
                TextColumn::make('status')
                    ->label('الحالة')
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'active' => 'success',
                        'expired' => 'gray',
                        'cancelled' => 'danger',
                        default => 'gray',
                    })
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'active' => 'نشط',
                        'expired' => 'منتهي',
                        'cancelled' => 'ملغي',
                        default => $state,
                    }),
            ])
            ->defaultSort('id', 'desc')
            ->filters([
                SelectFilter::make('status')->label('الحالة')->options([
                    'active' => 'نشط',
                    'expired' => 'منتهي',
                    'cancelled' => 'ملغي',
                ]),
            ])
            ->recordActions([
                Action::make('extend30')
                    ->label('تمديد +30 يوم')
                    ->icon('heroicon-o-plus-circle')
                    ->color('success')
                    ->visible(fn (Subscription $record): bool => $record->status === 'active')
                    ->action(function (Subscription $record): void {
                        $base = $record->ends_at && $record->ends_at->isFuture() ? $record->ends_at : now();
                        $record->update(['ends_at' => $base->copy()->addDays(30)]);
                        if ($record->user_id) {
                            AppNotification::create([
                                'user_id' => $record->user_id,
                                'title' => '🎉 تم تمديد باقتك',
                                'body' => "تم تمديد باقة {$record->plan_name} لمدة 30 يوماً إضافية بنجاح.",
                                'type' => 'subscription_extended',
                                'sound' => 'cash_register',
                            ]);
                        }
                        Notification::make()->title('تم تمديد الاشتراك 30 يوماً وإشعار المستخدم')->success()->send();
                    }),
                Action::make('cancelSub')
                    ->label('إلغاء')
                    ->icon('heroicon-o-x-circle')
                    ->color('danger')
                    ->requiresConfirmation()
                    ->visible(fn (Subscription $record): bool => $record->status === 'active')
                    ->action(function (Subscription $record): void {
                        $record->update(['status' => 'cancelled']);
                        Notification::make()->title('تم إلغاء الاشتراك')->warning()->send();
                    }),
                EditAction::make()->label('تعديل'),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListUserSubscriptions::route('/'),
        ];
    }
}
