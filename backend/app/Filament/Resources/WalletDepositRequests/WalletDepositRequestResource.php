<?php

namespace App\Filament\Resources\WalletDepositRequests;

use App\Filament\Resources\WalletDepositRequests\Pages\ListWalletDepositRequests;
use App\Models\AppNotification;
use App\Models\Wallet;
use App\Models\WalletDepositRequest;
use App\Models\WalletTransaction;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Support\Facades\DB;

class WalletDepositRequestResource extends Resource
{
    protected static ?string $model = WalletDepositRequest::class;

    protected static ?string $modelLabel = 'طلب تغذية محفظة';
    protected static ?string $pluralModelLabel = 'طلبات إيداع المحافظ';
    protected static ?string $navigationLabel = 'طلبات تغذية المحافظ';
    protected static string|\UnitEnum|null $navigationGroup = 'المستخدمين والاشتراكات';
    protected static ?int $navigationSort = 5;
    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-banknotes';

    public static function getNavigationBadge(): ?string
    {
        $count = WalletDepositRequest::where('status', 'pending')->count();
        return $count > 0 ? (string) $count : null;
    }

    public static function getNavigationBadgeColor(): ?string
    {
        return 'warning';
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('id', 'desc')
            ->columns([
                TextColumn::make('user.name')->label('المستخدم')->searchable()->weight('bold'),
                TextColumn::make('user.phone')->label('الهاتف')->searchable(),
                TextColumn::make('amount')->label('المبلغ')->money('lyd')->color('success')->weight('bold'),
                TextColumn::make('payment_method')->label('الطريقة'),
                TextColumn::make('reference_number')->label('رقم الإيصال / المرجع')->searchable(),
                ImageColumn::make('receipt_image')
                    ->label('صورة الإيصال')
                    ->disk('uploads')
                    ->square()
                    ->size(48)
                    ->url(fn (WalletDepositRequest $record): ?string => $record->receipt_image_url)
                    ->openUrlInNewTab(),
                TextColumn::make('status')
                    ->label('الحالة')
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'pending' => 'warning',
                        'approved' => 'success',
                        'rejected' => 'danger',
                        default => 'gray',
                    })
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'pending' => 'بانتظار التأكيد',
                        'approved' => 'معتمد ومضاف',
                        'rejected' => 'مرفوض',
                        default => $state,
                    }),
                TextColumn::make('created_at')->label('التاريخ')->dateTime('Y-m-d H:i')->sortable(),
            ])
            ->filters([
                SelectFilter::make('status')->label('الحالة')->options([
                    'pending' => 'بانتظار التأكيد',
                    'approved' => 'معتمد',
                    'rejected' => 'مرفوض',
                ]),
            ])
            ->recordActions([
                Action::make('approveDeposit')
                    ->label('اعتماد وإضافة الرصيد')
                    ->icon('heroicon-o-check-circle')
                    ->color('success')
                    ->requiresConfirmation()
                    ->visible(fn (WalletDepositRequest $record): bool => $record->status === 'pending')
                    ->action(function (WalletDepositRequest $record): void {
                        DB::transaction(function () use ($record): void {
                            $lockedReq = WalletDepositRequest::where('id', $record->id)->lockForUpdate()->firstOrFail();
                            if ($lockedReq->status !== 'pending') {
                                return;
                            }

                            $wallet = Wallet::where('user_id', $lockedReq->user_id)->lockForUpdate()->first();
                            if (! $wallet) {
                                $wallet = Wallet::create([
                                    'user_id' => $lockedReq->user_id,
                                    'available_balance' => 0,
                                    'held_balance' => 0,
                                ]);
                            }

                            $wallet->available_balance = (float) $wallet->available_balance + (float) $lockedReq->amount;
                            $wallet->save();

                            WalletTransaction::create([
                                'wallet_id' => $wallet->id,
                                'type' => 'deposit',
                                'amount' => (float) $lockedReq->amount,
                                'reference_id' => $lockedReq->reference_number ?: ('req_' . $lockedReq->id),
                                'description' => "تغذية محفظة معتمدة ({$lockedReq->payment_method})",
                            ]);

                            $lockedReq->update([
                                'status' => 'approved',
                                'reviewed_by' => auth()->id(),
                            ]);

                            AppNotification::create([
                                'user_id' => $lockedReq->user_id,
                                'title' => '💳 تم اعتماد تغذية محفظتك!',
                                'body' => 'تمت إضافة مبلغ ' . number_format((float) $lockedReq->amount, 0) . ' د.ل إلى رصيدك المتاح بنجاح.',
                                'type' => 'wallet',
                                'sound' => 'cash_register',
                                'action_url' => '/wallet',
                            ]);
                        });

                        Notification::make()->title('تم اعتماد الطلب وشحن المحفظة')->success()->send();
                    }),
                Action::make('rejectDeposit')
                    ->label('رفض')
                    ->icon('heroicon-o-x-circle')
                    ->color('danger')
                    ->requiresConfirmation()
                    ->visible(fn (WalletDepositRequest $record): bool => $record->status === 'pending')
                    ->action(function (WalletDepositRequest $record): void {
                        $record->update([
                            'status' => 'rejected',
                            'reviewed_by' => auth()->id(),
                        ]);
                        AppNotification::create([
                            'user_id' => $record->user_id,
                            'title' => '❌ تم رفض طلب تغذية المحفظة',
                            'body' => 'يرجى التأكد من صحة رقم الإيصال وإعادة إرسال الطلب.',
                            'type' => 'wallet',
                            'sound' => 'alert_horn',
                            'action_url' => '/wallet',
                        ]);
                        Notification::make()->title('تم رفض الطلب')->warning()->send();
                    }),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListWalletDepositRequests::route('/'),
        ];
    }
}
