<?php

namespace App\Filament\Resources\Categories\Schemas;

use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Schemas\Schema;
use App\Models\Category;

class CategoryForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('name')
                    ->label('اسم الفئة')
                    ->required(),

                Select::make('parent_id')
                    ->label('الفئة الرئيسية (فارغ إذا كانت رئيسية)')
                    ->options(fn () => Category::whereNull('parent_id')->pluck('name', 'id'))
                    ->nullable()
                    ->searchable(),

                Select::make('type')
                    ->label('نوع الفئة')
                    ->options([
                        'cars' => 'سيارات خاصة',
                        'trucks' => 'شاحنات ونقل',
                        'heavy' => 'معدات وآلات ثقيلة',
                    ])
                    ->required(),
            ]);
    }
}
