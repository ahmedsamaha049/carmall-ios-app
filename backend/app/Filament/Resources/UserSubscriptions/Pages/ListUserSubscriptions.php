<?php

namespace App\Filament\Resources\UserSubscriptions\Pages;

use App\Filament\Resources\UserSubscriptions\UserSubscriptionResource;
use App\Models\AppNotification;
use App\Models\Subscription;
use App\Models\SubscriptionPlan;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ListRecords;

class ListUserSubscriptions extends ListRecords
{
    protected static string $resource = UserSubscriptionResource::class;

    protected function getHeaderActions(): array
    {
        return [
            CreateAction::make()
                ->label('تفعيل باقة يدوياً لعضو')
                ->mutateDataUsing(function (array $data): array {
                    if (! empty($data['subscription_plan_id']) && ($plan = SubscriptionPlan::find($data['subscription_plan_id']))) {
                        $data['plan_name'] = $plan->name_ar;
                        $data['price'] = $plan->price;
                    }
                    return $data;
                })
                ->after(function (Subscription $record): void {
                    if ($record->user_id && $record->status === 'active') {
                        AppNotification::create([
                            'user_id' => $record->user_id,
                            'title' => '🌟 تم تفعيل باقتك الجديدة',
                            'body' => "تم تفعيل {$record->plan_name} لحسابك بنجاح حتى {$record->ends_at?->format('Y-m-d')}.",
                            'type' => 'subscription_activated',
                            'sound' => 'cash_register',
                        ]);
                    }
                }),
        ];
    }
}
