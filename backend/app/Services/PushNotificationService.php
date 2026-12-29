<?php

namespace App\Services;

use App\Models\AppNotification;
use App\Models\UserDeviceToken;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class PushNotificationService
{
    /**
     * إرسال إشعار Push عبر Firebase Cloud Messaging (HTTP v1) متوافق مع الاستضافة المشتركة بدون حزم إضافية
     */
    public function dispatchForAppNotification(AppNotification $notification): void
    {
        $serviceAccountPath = storage_path('app/firebase-service-account.json');
        if (! is_file($serviceAccountPath)) {
            return;
        }

        $query = UserDeviceToken::query();
        if ($notification->user_id !== null) {
            $query->where('user_id', $notification->user_id);
        }

        $tokens = $query->pluck('fcm_token')->unique()->values();
        if ($tokens->isEmpty()) {
            return;
        }

        $credentials = json_decode((string) file_get_contents($serviceAccountPath), true);
        if (! is_array($credentials) || empty($credentials['project_id'])) {
            return;
        }

        $accessToken = $this->getAccessToken($credentials);
        if (! $accessToken) {
            return;
        }

        $projectId = $credentials['project_id'];
        $endpoint = "https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send";

        $soundMap = [
            'notification_chime' => ['channel' => 'carmall_chime_v3', 'android' => 'notification_chime', 'ios' => 'notification_chime.wav'],
            'auction_bell' => ['channel' => 'carmall_bell_v3', 'android' => 'auction_bell', 'ios' => 'auction_bell.wav'],
            'cash_register' => ['channel' => 'carmall_cash_v3', 'android' => 'cash_register', 'ios' => 'cash_register.wav'],
            'alert_horn' => ['channel' => 'carmall_horn_v3', 'android' => 'alert_horn', 'ios' => 'alert_horn.wav'],
            'carmall_alert' => ['channel' => 'carmall_high_priority_v3', 'android' => 'carmall_alert', 'ios' => 'carmall_alert.wav'],
        ];

        $recipientSound = null;
        if ($notification->user_id !== null) {
            $recipientSound = \App\Models\User::where('id', $notification->user_id)->value('notification_sound');
        }
        $soundKey = (string) ($notification->sound ?: ($recipientSound ?: 'notification_chime'));
        $soundCfg = $soundMap[$soundKey] ?? $soundMap['notification_chime'];

        $dataPayload = [
            'notification_id' => (string) $notification->id,
            'type' => (string) ($notification->type ?? 'broadcast'),
            'sound' => $soundKey,
            'action_url' => (string) ($notification->action_url ?? ''),
        ];

        if (is_array($notification->data)) {
            foreach ($notification->data as $key => $val) {
                $dataPayload[(string) $key] = is_scalar($val) ? (string) $val : json_encode($val);
            }
        }

        foreach ($tokens as $fcmToken) {
            try {
                $res = Http::withToken($accessToken)
                    ->timeout(6)
                    ->post($endpoint, [
                        'message' => [
                            'token' => $fcmToken,
                            'notification' => [
                                'title' => $notification->title,
                                'body' => $notification->body,
                            ],
                            'data' => $dataPayload,
                            'android' => [
                                'priority' => 'HIGH',
                                'notification' => [
                                    'channel_id' => $soundCfg['channel'],
                                    'sound' => $soundCfg['android'],
                                    'notification_priority' => 'PRIORITY_MAX',
                                    'default_vibrate_timings' => true,
                                    'visibility' => 'PUBLIC',
                                ],
                            ],
                            'apns' => [
                                'headers' => [
                                    'apns-priority' => '10',
                                    'apns-push-type' => 'alert',
                                ],
                                'payload' => [
                                    'aps' => [
                                        'alert' => [
                                            'title' => $notification->title,
                                            'body' => $notification->body,
                                        ],
                                        'sound' => $soundCfg['ios'],
                                        'badge' => 1,
                                        'content-available' => 1,
                                    ],
                                ],
                            ],
                        ],
                    ]);

                // حذف التوكن المنتهي الصلاحية أو غير المسجل
                if ($res->status() === 404 || ($res->status() === 400 && str_contains($res->body(), 'UNREGISTERED'))) {
                    UserDeviceToken::where('fcm_token', $fcmToken)->delete();
                }
            } catch (\Throwable $e) {
                Log::warning('FCM push failed: ' . $e->getMessage());
            }
        }
    }

    protected function getAccessToken(array $credentials): ?string
    {
        return Cache::remember('fcm_oauth_access_token', 2800, function () use ($credentials) {
            if (empty($credentials['client_email']) || empty($credentials['private_key'])) {
                return null;
            }

            $now = time();
            $header = $this->base64UrlEncode(json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
            $claims = $this->base64UrlEncode(json_encode([
                'iss' => $credentials['client_email'],
                'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
                'aud' => 'https://oauth2.googleapis.com/token',
                'iat' => $now,
                'exp' => $now + 3600,
            ]));

            $signature = '';
            $unsigned = "{$header}.{$claims}";
            $signed = openssl_sign($unsigned, $signature, $credentials['private_key'], OPENSSL_ALGO_SHA256);
            if (! $signed) {
                return null;
            }

            $jwt = "{$unsigned}." . $this->base64UrlEncode($signature);

            $response = Http::asForm()->timeout(8)->post('https://oauth2.googleapis.com/token', [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $jwt,
            ]);

            if (! $response->successful()) {
                return null;
            }

            return $response->json('access_token');
        });
    }

    protected function base64UrlEncode(string $data): string
    {
        return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
    }
}
