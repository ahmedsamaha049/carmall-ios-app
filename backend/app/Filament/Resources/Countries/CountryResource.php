<?php

namespace App\Filament\Resources\Countries;

use App\Filament\Resources\Countries\Pages\ListCountries;
use App\Models\Country;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Components\Grid;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class CountryResource extends Resource
{
    protected static ?string $model = Country::class;

    protected static ?string $modelLabel = 'دولة';
    protected static ?string $pluralModelLabel = 'الدول';
    protected static ?string $navigationLabel = 'الدول';
    protected static string|\UnitEnum|null $navigationGroup = 'الإعدادات والمناطق';
    protected static ?int $navigationSort = 1;
    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-globe-alt';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Grid::make(2)->schema([
                TextInput::make('name_ar')->label('اسم الدولة (عربي)')->required()->maxLength(100),
                TextInput::make('name_en')->label('اسم الدولة (إنجليزي)')->maxLength(100),
                TextInput::make('code')->label('الرمز (مثل LY, EG)')->required()->maxLength(10)->unique(ignoreRecord: true),
                TextInput::make('flag')->label('العلم (إيموجي مثل 🇱🇾)')->maxLength(20),
                TextInput::make('currency_code')->label('رمز العملة (مثل LYD, USD, EUR)')->default('LYD')->required()->maxLength(10),
                TextInput::make('currency_symbol')->label('علامة العملة (مثل د.ل, $, €)')->default('د.ل')->required()->maxLength(15),
                TextInput::make('dial_code')->label('مفتاح الاتصال (مثل +218)')->maxLength(15),
                TextInput::make('sort_order')->label('الترتيب')->numeric()->default(0),
            ]),
            Toggle::make('is_active')->label('الدولة مفعّلة')->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('sort_order', 'asc')
            ->columns([
                TextColumn::make('flag')->label('العلم'),
                TextColumn::make('name_ar')->label('الدولة')->searchable()->weight('bold'),
                TextColumn::make('code')->label('الرمز')->badge()->color('info'),
                TextColumn::make('currency_symbol')->label('العملة')->badge()->color('success'),
                TextColumn::make('cities_count')->label('المدن')->counts('cities')->badge(),
                IconColumn::make('is_active')->label('مفعّلة')->boolean(),
            ])
            ->recordActions([
                EditAction::make(),
                DeleteAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListCountries::route('/'),
        ];
    }
}
