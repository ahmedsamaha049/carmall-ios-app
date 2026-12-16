<?php

namespace App\Filament\Resources\VehicleModels\Schemas;

use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Schema;
use App\Models\Category;

class VehicleModelForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Select::make('brand_id')
                    ->relationship('brand', 'name')
                    ->label('الماركة / الشركة التابع لها')
                    ->searchable()
                    ->preload()
                    ->required(),
                TextInput::make('name')
                    ->label('اسم الموديل / الطراز')
                    ->required(),
                Select::make('equipment_type')
                    ->label('نوع المعدة أو الآلة (للمعدات والآلات الثقيلة)')
                    ->options(fn () => Category::where('type', 'heavy')->whereNotNull('parent_id')->pluck('name', 'name'))
                    ->searchable()
                    ->nullable()
                    ->helperText('اتركه فارغاً إذا كان الموديل سيارة عادية أو شاحنة نقل'),
                Toggle::make('is_active')
                    ->label('مفعل')
                    ->default(true)
                    ->required(),
            ]);
    }
}
