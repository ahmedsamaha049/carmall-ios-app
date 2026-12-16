<?php

namespace App\Filament\Resources\Users\Schemas;

use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Components\Grid;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class UserForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('معلومات المستخدم والحساب')
                    ->schema([
                        FileUpload::make('avatar')
                            ->label('الصورة الشخصية')
                            ->image()
                            ->avatar()
                            ->disk('public')
                            ->directory('avatars')
                            ->columnSpanFull(),

                        Grid::make(2)->schema([
                            TextInput::make('name')
                                ->label('الاسم الكامل')
                                ->required(),

                            TextInput::make('email')
                                ->label('البريد الإلكتروني')
                                ->email()
                                ->unique(ignoreRecord: true)
                                ->required(),

                            TextInput::make('phone')
                                ->label('رقم الهاتف')
                                ->tel()
                                ->unique(ignoreRecord: true),

                            Select::make('account_type')
                                ->label('نوع الحساب')
                                ->options([
                                    'user' => 'مستخدم فردي',
                                    'showroom' => 'صاحب معرض / تاجر',
                                    'admin' => 'مدير نظام (Admin)',
                                ])
                                ->default('user')
                                ->required(),
                        ]),

                        TextInput::make('password')
                            ->label('كلمة المرور')
                            ->password()
                            ->dehydrateStateUsing(fn ($state) => filled($state) ? bcrypt($state) : null)
                            ->dehydrated(fn ($state) => filled($state))
                            ->required(fn (string $context): bool => $context === 'create'),

                        Grid::make(2)->schema([
                            Toggle::make('is_active')
                                ->label('الحساب نشط وغير محظور')
                                ->default(true),

                            Toggle::make('two_factor_enabled')
                                ->label('تفعيل التحقق بخطوتين (2FA)')
                                ->default(false),
                        ]),
                    ]),
            ]);
    }
}
