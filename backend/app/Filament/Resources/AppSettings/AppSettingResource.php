<?php

namespace App\Filament\Resources\AppSettings;

use App\Filament\Resources\AppSettings\Pages\ListAppSettings;
use App\Models\AppSetting;
use BackedEnum;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class AppSettingResource extends Resource
{
    protected static ?string $model = AppSetting::class;

    protected static ?string $modelLabel = 'إعداد منصة';
    protected static ?string $pluralModelLabel = 'إعدادات المنصة';
    protected static ?string $navigationLabel = 'إعدادات المنصة والدعم';
    protected static string|\UnitEnum|null $navigationGroup = 'الإعدادات والمناطق';
    protected static ?int $navigationSort = 3;
    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-cog-6-tooth';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('label')->label('الوصف')->disabled(),
            TextInput::make('key')->label('المفتاح')->disabled(),
            Textarea::make('value')->label('القيمة')->rows(3)->required(),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('label')->label('الإعداد')->weight('bold')->searchable(),
                TextColumn::make('group')
                    ->label('القسم')
                    ->badge()
                    ->formatStateUsing(fn (string $state): string => match ($state) {
                        'support' => 'الدعم والتواصل',
                        'payment' => 'الحساب البنكي',
                        'auction' => 'المزادات',
                        'links' => 'روابط المتاجر',
                        default => 'عام',
                    }),
                TextColumn::make('value')->label('القيمة الحالية')->limit(55)->copyable(),
            ])
            ->filters([
                SelectFilter::make('group')->label('القسم')->options([
                    'support' => 'الدعم والتواصل',
                    'payment' => 'الحساب البنكي',
                    'auction' => 'المزادات',
                    'links' => 'روابط المتاجر',
                ]),
            ])
            ->recordActions([
                EditAction::make()->label('تعديل'),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListAppSettings::route('/'),
        ];
    }
}
