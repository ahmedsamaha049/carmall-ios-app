<?php

namespace App\Filament\Resources\Cities;

use App\Filament\Resources\Cities\Pages\ListCities;
use App\Models\City;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class CityResource extends Resource
{
    protected static ?string $model = City::class;

    protected static ?string $modelLabel = 'مدينة';
    protected static ?string $pluralModelLabel = 'المدن';
    protected static ?string $navigationLabel = 'المدن';
    protected static string|\UnitEnum|null $navigationGroup = 'الإعدادات والمناطق';
    protected static ?int $navigationSort = 2;
    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-map-pin';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Select::make('country_id')
                ->label('الدولة')
                ->relationship('country', 'name_ar')
                ->searchable()
                ->preload()
                ->required(),
            TextInput::make('name')
                ->label('اسم المدينة')
                ->required()
                ->maxLength(120),
            Toggle::make('is_active')
                ->label('المدينة مفعّلة')
                ->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('id', 'desc')
            ->columns([
                TextColumn::make('country.name_ar')->label('الدولة')->badge()->color('info')->sortable(),
                TextColumn::make('name')->label('اسم المدينة')->searchable()->weight('bold'),
                IconColumn::make('is_active')->label('مفعّلة')->boolean(),
            ])
            ->filters([
                SelectFilter::make('country_id')->label('الدولة')->relationship('country', 'name_ar'),
            ])
            ->recordActions([
                EditAction::make(),
                DeleteAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListCities::route('/'),
        ];
    }
}
