<?php

namespace App\Filament\Resources\Auctions\Pages;

use App\Filament\Resources\Auctions\AuctionResource;
use App\Services\AuctionService;
use Filament\Actions\Action;
use Filament\Actions\DeleteAction;
use Filament\Notifications\Notification;
use Filament\Resources\Pages\EditRecord;

class EditAuction extends EditRecord
{
    protected static string $resource = AuctionResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Action::make('closeAuction')
                ->label('ترسية وإنهاء المزاد الآن')
                ->icon('heroicon-o-check-badge')
                ->color('success')
                ->requiresConfirmation()
                ->modalHeading('تأكيد إنهاء وترسية المزاد')
                ->modalDescription('سيتم تحديد الفائز بأعلى مزايدة وخصم تأمينه واسترداد تأمينات باقي المشاركين فوراً.')
                ->visible(fn (): bool => in_array($this->record->status, ['live', 'upcoming'], true))
                ->action(function (): void {
                    app(AuctionService::class)->closeAuction($this->record);
                    $this->refreshFormData(['status', 'winner_id', 'current_bid']);
                    Notification::make()
                        ->title('تمت ترسية المزاد وتسوية المحافظ بنجاح')
                        ->success()
                        ->send();
                }),
            Action::make('cancelAuction')
                ->label('إلغاء واسترداد التأمينات')
                ->icon('heroicon-o-x-circle')
                ->color('danger')
                ->requiresConfirmation()
                ->visible(fn (): bool => in_array($this->record->status, ['live', 'upcoming'], true))
                ->action(function (): void {
                    app(AuctionService::class)->cancelAuction($this->record);
                    $this->refreshFormData(['status', 'winner_id']);
                    Notification::make()
                        ->title('تم إلغاء المزاد واسترداد التأمينات')
                        ->warning()
                        ->send();
                }),
            DeleteAction::make(),
        ];
    }
}
