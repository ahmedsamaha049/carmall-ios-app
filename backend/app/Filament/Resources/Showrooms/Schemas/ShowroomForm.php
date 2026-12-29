<?php

namespace App\Filament\Resources\Showrooms\Schemas;

use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Components\Grid;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class ShowroomForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('بيانات المعرض')
                    ->schema([
                        FileUpload::make('logo')
                            ->label('شعار المعرض')
                            ->image()
                            ->disk('uploads')
                            ->directory('showrooms')
                            ->visibility('public')
                            ->openable()
                            ->downloadable()
                            ->columnSpanFull(),

                        Grid::make(2)->schema([
                            TextInput::make('name')
                                ->label('اسم المعرض')
                                ->required()
                                ->maxLength(255),

                            Select::make('user_id')
                                ->label('صاحب المعرض')
                                ->relationship('owner', 'name')
                                ->searchable()
                                ->required(),
                        ]),

                        Textarea::make('description')
                            ->label('نبذة عن المعرض')
                            ->rows(3)
                            ->columnSpanFull(),

                        Toggle::make('is_active')
                            ->label('المعرض نشط ومعتمد')
                            ->default(true),
                    ]),
            ]);
    }
}
