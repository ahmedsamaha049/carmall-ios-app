<?php

namespace App\Filament\Resources\CarRequests\Pages;

use App\Filament\Resources\CarRequests\CarRequestResource;
use Filament\Resources\Pages\ListRecords;

class ListCarRequests extends ListRecords
{
    protected static string $resource = CarRequestResource::class;
}
