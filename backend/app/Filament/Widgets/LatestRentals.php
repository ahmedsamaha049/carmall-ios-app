<?php

namespace App\Filament\Widgets;

use App\Models\Rental;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Widgets\TableWidget;

class LatestRentals extends TableWidget
{
    protected int | string | array $columnSpan = 'full';
    protected static ?int $sort = 3;
    protected static ?string $heading = 'أحدث الحجوزات (التأجير)';

    public function table(Table $table): Table
    {
        return $table
            ->query(Rental::query()->with(['user:id,name', 'vehicle:id,ad_title'])->latest()->limit(5))
            ->columns([
                TextColumn::make('user.name')
                    ->label('العميل'),
                TextColumn::make('vehicle.ad_title')
                    ->label('السيارة')
                    ->limit(35),
                TextColumn::make('total_price')
                    ->label('الإجمالي')
                    ->money('lyd')
                    ->color('primary')
                    ->weight('bold'),
                TextColumn::make('status')
                    ->label('الحالة')
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'pending' => 'warning',
                        'active' => 'success',
                        'completed' => 'primary',
                        'cancelled' => 'danger',
                        default => 'gray',
                    }),
            ])
            ->paginated(false);
    }
}
