<?php

namespace App\Filament\Widgets;

use App\Models\Showroom;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Widgets\TableWidget;

class LatestShowrooms extends TableWidget
{
    protected int | string | array $columnSpan = 'full';
    protected static ?int $sort = 4;
    protected static ?string $heading = 'أحدث المعارض';

    public function table(Table $table): Table
    {
        return $table
            ->query(Showroom::query()->with(['owner:id,name'])->latest()->limit(5))
            ->columns([
                ImageColumn::make('logo')
                    ->label('الشعار')
                    ->circular(),
                TextColumn::make('name')
                    ->label('اسم المعرض')
                    ->weight('bold'),
                TextColumn::make('owner.name')
                    ->label('المالك'),
                IconColumn::make('is_active')
                    ->label('نشط')
                    ->boolean(),
            ])
            ->paginated(false);
    }
}
