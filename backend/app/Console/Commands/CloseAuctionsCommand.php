<?php

namespace App\Console\Commands;

use App\Services\AuctionService;
use Illuminate\Console\Command;

class CloseAuctionsCommand extends Command
{
    protected $signature = 'auctions:close';

    protected $description = 'Activate scheduled auctions and close expired auctions with deposit settlement';

    public function handle(AuctionService $auctionService): int
    {
        $result = $auctionService->syncAuctionStatuses();

        $this->info("Activated {$result['activated']} auctions, closed {$result['closed']} auctions.");

        return self::SUCCESS;
    }
}
