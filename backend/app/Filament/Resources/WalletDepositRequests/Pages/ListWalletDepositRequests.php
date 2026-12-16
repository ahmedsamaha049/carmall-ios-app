<?php

namespace App\Filament\Resources\WalletDepositRequests\Pages;

use App\Filament\Resources\WalletDepositRequests\WalletDepositRequestResource;
use Filament\Resources\Pages\ListRecords;

class ListWalletDepositRequests extends ListRecords
{
    protected static string $resource = WalletDepositRequestResource::class;
}
