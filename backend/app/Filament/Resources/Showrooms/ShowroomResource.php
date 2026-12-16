<?php

namespace App\Filament\Resources\Showrooms;

use App\Filament\Resources\Showrooms\Pages\CreateShowroom;
use App\Filament\Resources\Showrooms\Pages\EditShowroom;
use App\Filament\Resources\Showrooms\Pages\ListShowrooms;
use App\Filament\Resources\Showrooms\Schemas\ShowroomForm;
use App\Filament\Resources\Showrooms\Tables\ShowroomsTable;
use App\Models\Showroom;
use BackedEnum;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Table;

class ShowroomResource extends Resource
{
    protected static ?string $model = Showroom::class;

    protected static ?string $modelLabel = 'معرض';
    protected static ?string $pluralModelLabel = 'المعارض';
    protected static ?string $navigationLabel = 'المعارض';
    protected static string|\UnitEnum|null $navigationGroup = 'إدارة السيارات والمزادات';
    protected static ?int $navigationSort = 3;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-building-storefront';

    public static function form(Schema $schema): Schema
    {
        return ShowroomForm::configure($schema);
    }

    public static function table(Table $table): Table
    {
        return ShowroomsTable::configure($table);
    }

    public static function getRelations(): array
    {
        return [
            //
        ];
    }

    public static function getPages(): array
    {
        return [
            'index' => ListShowrooms::route('/'),
            'create' => CreateShowroom::route('/create'),
            'edit' => EditShowroom::route('/{record}/edit'),
        ];
    }
}
