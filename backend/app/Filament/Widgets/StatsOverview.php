<?php

namespace App\Filament\Widgets;

use App\Models\Auction;
use App\Models\Rental;
use App\Models\Showroom;
use App\Models\User;
use App\Models\Vehicle;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;
use Illuminate\Support\Facades\Cache;

class StatsOverview extends StatsOverviewWidget
{
    protected ?string $pollingInterval = '30s';

    protected function getStats(): array
    {
        $stats = Cache::remember('admin.dashboard.stats', 30, function () {
            return [
                'liveAuctions' => Auction::where('status', 'live')->count(),
                'totalVehicles' => Vehicle::count(),
                'rentalsCount' => Rental::count(),
                'usersCount' => User::where('is_active', true)->count(),
                'showroomsCount' => Showroom::where('is_active', true)->count(),
            ];
        });

        return [
            Stat::make('المزادات النشطة الآن', (string) $stats['liveAuctions'])
                ->description('مزادات مباشرة جارية')
                ->descriptionIcon('heroicon-m-bolt')
                ->color('success'),

            Stat::make('إجمالي المركبات والإعلانات', (string) $stats['totalVehicles'])
                ->description('سيارات معروضة للبيع والمزاد والإيجار')
                ->descriptionIcon('heroicon-m-truck')
                ->color('primary'),

            Stat::make('حجوزات التأجير', (string) $stats['rentalsCount'])
                ->description('إجمالي طلبات وحجوزات الإيجار')
                ->descriptionIcon('heroicon-m-key')
                ->color('warning'),

            Stat::make('المستخدمين والمعارض', "{$stats['usersCount']} / {$stats['showroomsCount']}")
                ->description('مستخدم نشط / معرض معتمد')
                ->descriptionIcon('heroicon-m-users')
                ->color('info'),
        ];
    }
}
