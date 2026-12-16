<?php

declare(strict_types=1);

use App\Models\User;
use App\Models\Wallet;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Hash;

// زر الحذف الذاتي للملف بعد الانتهاء
if ($_SERVER['REQUEST_METHOD'] === 'POST' && ($_POST['action'] ?? '') === 'self_delete') {
    $deleted = @unlink(__FILE__);
    header('Content-Type: text/html; charset=utf-8');
    echo $deleted
        ? '<html lang="ar" dir="rtl"><body style="background:#0A0E1A;color:#4ADE80;font-family:Tahoma,sans-serif;text-align:center;padding:60px;"><h2>✅ تم حذف ملف setup.php بنجاح وأصبح الموقع آمناً.</h2><a href="/admin" style="color:#FF6B00;font-size:18px;">الانتقال إلى لوحة التحكم /admin</a></body></html>'
        : '<html lang="ar" dir="rtl"><body style="background:#0A0E1A;color:#F87171;font-family:Tahoma,sans-serif;text-align:center;padding:60px;"><h2>⚠️ تعذر الحذف التلقائي، يرجى حذف public/setup.php يدوياً من مدير الملفات.</h2></body></html>';
    exit;
}

$basePath = dirname(__DIR__);
require $basePath . '/vendor/autoload.php';
$app = require $basePath . '/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

$steps = [];

$runArtisan = function (string $label, string $command, array $params = []) use (&$steps): void {
    try {
        $exitCode = Artisan::call($command, $params);
        $output = trim(Artisan::output());
        $steps[] = [
            'label' => $label,
            'ok' => $exitCode === 0,
            'output' => $output !== '' ? $output : 'تم التنفيذ بنجاح.',
        ];
    } catch (Throwable $e) {
        $steps[] = [
            'label' => $label,
            'ok' => false,
            'output' => $e->getMessage(),
        ];
    }
};

// 1. مسح الكاش القديم وتهيئة الإعدادات
$runArtisan('1. مسح الكاش القديم (optimize:clear)', 'optimize:clear');

// 2. تهجير قاعدة البيانات
$runArtisan('2. تهجير قاعدة البيانات (migrate --force)', 'migrate', ['--force' => true]);

// 3. زراعة البيانات الأساسية (الماركات، الموديلات، الفئات، المدن)
$runArtisan('3. إضافة البيانات الأساسية (db:seed)', 'db:seed', ['--force' => true]);

// 4. زراعة باقات الاشتراكات
$runArtisan('4. إضافة باقات الاشتراكات (SubscriptionPlanSeeder)', 'db:seed', [
    '--class' => 'Database\\Seeders\\SubscriptionPlanSeeder',
    '--force' => true,
]);

// 5. إنشاء حساب مدير النظام الافتراضي (Admin) إن لم يكن موجوداً
try {
    $adminEmail = 'admin@carmall.online';
    $admin = User::firstOrCreate(
        ['email' => $adminEmail],
        [
            'name' => 'مدير منصة CarMall',
            'phone' => '0910000000',
            'password' => Hash::make('CarMall@Admin2026'),
            'account_type' => 'admin',
            'is_active' => true,
            'is_onboarded' => true,
            'two_factor_enabled' => false,
        ]
    );

    if ($admin->account_type !== 'admin' || ! $admin->is_active) {
        $admin->account_type = 'admin';
        $admin->is_active = true;
        $admin->save();
    }

    Wallet::firstOrCreate(
        ['user_id' => $admin->id],
        ['available_balance' => 0, 'held_balance' => 0]
    );

    // إنشاء حساب المراجعة التجريبي لمتجر Google Play و App Store (بدون 2FA وبمحفظة مشحونة)
    $reviewerEmail = 'reviewer@carmall.online';
    $reviewer = User::firstOrCreate(
        ['email' => $reviewerEmail],
        [
            'name' => 'Google Play Reviewer',
            'phone' => '0919999999',
            'password' => Hash::make('CarMall@Review2026'),
            'account_type' => 'user',
            'is_active' => true,
            'is_onboarded' => true,
            'two_factor_enabled' => false,
        ]
    );
    Wallet::firstOrCreate(
        ['user_id' => $reviewer->id],
        ['available_balance' => 25000, 'held_balance' => 0]
    );

    $steps[] = [
        'label' => '5. تجهيز حساب المدير وحساب مراجعة متجر Google Play',
        'ok' => true,
        'output' => "المدير (/admin): {$adminEmail} | كلمة المرور: CarMall@Admin2026\nمراجعة جوجل بلاي (التطبيق): {$reviewerEmail} | كلمة المرور: CarMall@Review2026 | الرصيد: 25,000 د.ل",
    ];
} catch (Throwable $e) {
    $steps[] = [
        'label' => '5. تجهيز حساب مدير لوحة التحكم (Admin)',
        'ok' => false,
        'output' => $e->getMessage(),
    ];
}

// 6. ربط مجلد التخزين (storage:link)
try {
    $exitCode = Artisan::call('storage:link');
    $steps[] = [
        'label' => '6. ربط مجلد الصور والتخزين (storage:link)',
        'ok' => true,
        'output' => trim(Artisan::output()) ?: 'تم ربط public/storage بنجاح.',
    ];
} catch (Throwable $e) {
    $steps[] = [
        'label' => '6. ربط مجلد الصور والتخزين (storage:link)',
        'ok' => true,
        'output' => 'ملاحظة: الرابط الرمزي غير متاح في هذه الاستضافة، ولكن المسار الاحتياطي /storage/{path} مفعّل تلقائياً وسيخدم الصور بنجاح.',
    ];
}

// 7. تفعيل كاش الإنتاج للإعدادات والمسارات والعروض
$runArtisan('7. تخزين الإعدادات في الكاش (config:cache)', 'config:cache');
$runArtisan('8. تخزين المسارات في الكاش (route:cache)', 'route:cache');
$runArtisan('9. تخزين القوالب في الكاش (view:cache)', 'view:cache');

?>
<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>إعداد وتهيئة منصة CarMall</title>
    <style>
        body { background:#0A0E1A; color:#F8FAFC; font-family:Tahoma,Arial,sans-serif; padding:24px; line-height:1.7; }
        .wrap { max-width:820px; margin:0 auto; }
        .header { background:#131826; border:1px solid rgba(255,255,255,.1); border-radius:16px; padding:20px; text-align:center; margin-bottom:20px; }
        .step { background:#131826; border:1px solid rgba(255,255,255,.08); border-radius:12px; padding:14px 18px; margin-bottom:12px; }
        .ok { border-right:4px solid #22C55E; }
        .err { border-right:4px solid #EF4444; }
        .title { font-weight:bold; font-size:15px; margin-bottom:6px; }
        .out { background:#0B0F19; padding:10px; border-radius:8px; font-family:monospace; font-size:12.5px; color:#CBD5E1; white-space:pre-wrap; direction:ltr; text-align:left; }
        .actions { margin-top:22px; display:flex; gap:12px; flex-wrap:wrap; justify-content:center; }
        button, a.btn { padding:12px 22px; border-radius:10px; font-weight:bold; font-size:14px; cursor:pointer; border:none; text-decoration:none; }
        .del { background:#EF4444; color:#fff; }
        .adm { background:#FF6B00; color:#fff; }
    </style>
</head>
<body>
<div class="wrap">
    <div class="header">
        <h2>🚀 تهيئة وإعداد منصة CarMall على الاستضافة</h2>
        <p style="color:#94A3B8;margin:6px 0 0;">تأكد من حذف هذا الملف فور انتهاء الإعداد.</p>
    </div>

    <?php foreach ($steps as $s): ?>
        <div class="step <?= $s['ok'] ? 'ok' : 'err' ?>">
            <div class="title"><?= $s['ok'] ? '✅' : '❌' ?> <?= htmlspecialchars($s['label'], ENT_QUOTES, 'UTF-8') ?></div>
            <div class="out"><?= htmlspecialchars($s['output'], ENT_QUOTES, 'UTF-8') ?></div>
        </div>
    <?php endforeach; ?>

    <div class="actions">
        <form method="POST" onsubmit="return confirm('هل أنت متأكد من حذف setup.php نهائياً الآن؟');">
            <input type="hidden" name="action" value="self_delete">
            <button type="submit" class="del">🗑️ حذف setup.php الآن</button>
        </form>
        <a href="/admin" class="btn adm">لوحة التحكم (/admin)</a>
    </div>
</div>
</body>
</html>
