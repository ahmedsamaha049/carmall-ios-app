<?php

namespace App\Filament\Resources\Wallets;

use App\Filament\Resources\Wallets\Pages\CreateWallet;
use App\Filament\Resources\Wallets\Pages\EditWallet;
use App\Filament\Resources\Wallets\Pages\ListWallets;
use App\Filament\Resources\Wallets\RelationManagers\TransactionsRelationManager;
use App\Models\Wallet;
use App\Models\WalletTransaction;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Schemas\Components\Grid;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Support\Facades\DB;

class WalletResource extends Resource
{
    protected static ?string $model = Wallet::class;

    protected static ?string $modelLabel = 'محفظة';
    protected static ?string $pluralModelLabel = 'المحافظ والأرصدة';
    protected static ?string $navigationLabel = 'المحافظ والأرصدة';
    protected static string|\UnitEnum|null $navigationGroup = 'المستخدمين والاشتراكات';
    protected static ?int $navigationSort = 4;
    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-wallet';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Section::make('إدارة رصيد المحفظة')
                ->schema([
                    Select::make('user_id')
                        ->label('صاحب المحفظة')
                        ->relationship('user', 'name')
                        ->searchable()
                        ->unique(ignoreRecord: true)
                        ->required(),
                    Grid::make(2)->schema([
                        TextInput::make('available_balance')
                            ->label('الرصيد المتاح (د.ل)')
                            ->numeric()
                            ->prefix('LYD')
                            ->default(0)
                            ->required(),
                        TextInput::make('held_balance')
                            ->label('الرصيد المحجوز للتأمين (د.ل)')
                            ->numeric()
                            ->prefix('LYD')
                            ->default(0)
                            ->required(),
                    ]),
                ]),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('user.name')->label('المستخدم')->searchable()->weight('bold'),
                TextColumn::make('user.phone')->label('الهاتف')->searchable(),
                TextColumn::make('available_balance')->label('الرصيد المتاح')->money('lyd')->color('success')->sortable(),
                TextColumn::make('held_balance')->label('الرصيد المحجوز')->money('lyd')->color('warning')->sortable(),
                TextColumn::make('updated_at')->label('آخر تحديث')->dateTime('Y-m-d H:i')->sortable(),
            ])
            ->recordActions([
                Action::make('depositFunds')
                    ->label('شحن')
                    ->icon('heroicon-o-plus-circle')
                    ->color('success')
                    ->form([
                        TextInput::make('amount')
                            ->label('المبلغ المطلوب إضافته (د.ل)')
                            ->numeric()
                            ->minValue(1)
                            ->required(),
                        TextInput::make('description')
                            ->label('السبب / الملاحظة')
                            ->default('شحن رصيد من الإدارة')
                            ->required(),
                    ])
                    ->action(function (Wallet $record, array $data): void {
                        $amount = (float) $data['amount'];
                        DB::transaction(function () use ($record, $amount, $data): void {
                            $locked = Wallet::where('id', $record->id)->lockForUpdate()->firstOrFail();
                            $locked->available_balance = (float) $locked->available_balance + $amount;
                            $locked->save();

                            WalletTransaction::create([
                                'wallet_id' => $locked->id,
                                'type' => 'deposit',
                                'amount' => $amount,
                                'reference_id' => 'admin_dep_' . time(),
                                'description' => $data['description'],
                            ]);
                        });

                        Notification::make()
                            ->title('تم شحن المحفظة بنجاح')
                            ->success()
                            ->send();
                    }),
                Action::make('deductFunds')
                    ->label('خصم')
                    ->icon('heroicon-o-minus-circle')
                    ->color('danger')
                    ->form([
                        TextInput::make('amount')
                            ->label('المبلغ المطلوب خصمه (د.ل)')
                            ->numeric()
                            ->minValue(1)
                            ->required(),
                        TextInput::make('description')
                            ->label('سبب الخصم')
                            ->default('تسوية / خصم إداري')
                            ->required(),
                    ])
                    ->action(function (Wallet $record, array $data): void {
                        $amount = (float) $data['amount'];
                        if ((float) $record->available_balance < $amount) {
                            Notification::make()
                                ->title('الرصيد المتاح غير كافٍ للخصم')
                                ->danger()
                                ->send();
                            return;
                        }
                        DB::transaction(function () use ($record, $amount, $data): void {
                            $locked = Wallet::where('id', $record->id)->lockForUpdate()->firstOrFail();
                            $locked->available_balance = (float) $locked->available_balance - $amount;
                            $locked->save();

                            WalletTransaction::create([
                                'wallet_id' => $locked->id,
                                'type' => 'withdraw',
                                'amount' => -$amount,
                                'reference_id' => 'admin_wd_' . time(),
                                'description' => $data['description'],
                            ]);
                        });

                        Notification::make()
                            ->title('تم خصم المبلغ وتسجيل الحركة بنجاح')
                            ->warning()
                            ->send();
                    }),
                EditAction::make(),
            ]);
    }

    public static function getRelations(): array
    {
        return [
            TransactionsRelationManager::class,
        ];
    }

    public static function getPages(): array
    {
        return [
            'index' => ListWallets::route('/'),
            'create' => CreateWallet::route('/create'),
            'edit' => EditWallet::route('/{record}/edit'),
        ];
    }
}
