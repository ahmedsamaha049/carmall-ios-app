<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// الصفحات القانونية وصفحة حذف الحساب ومعايير الأطفال الرسمية لمتجر Google Play و App Store
Route::get('/privacy-policy', fn () => view('legal.page', ['slug' => 'privacy', 'title' => 'سياسة الخصوصية']));
Route::get('/terms', fn () => view('legal.page', ['slug' => 'terms', 'title' => 'شروط الاستخدام']));
Route::get('/child-safety', fn () => view('legal.page', ['slug' => 'child-safety', 'title' => 'معايير سلامة الأطفال (CSAE)']));
Route::get('/delete-account', fn () => view('legal.page', ['slug' => 'delete-account', 'title' => 'حذف الحساب والبيانات']));

// مسار احتياطي آمن لخدمة الصور المرفوعة إذا كانت الاستضافة المشتركة تمنع storage:link (symlink)
Route::get('/storage/{path}', function (string $path) {
    $baseDir = realpath(storage_path('app/public'));
    $targetPath = $baseDir ? realpath($baseDir . DIRECTORY_SEPARATOR . $path) : false;

    if (! $baseDir || ! $targetPath || ! str_starts_with($targetPath, $baseDir . DIRECTORY_SEPARATOR) || ! is_file($targetPath)) {
        abort(404);
    }

    return response()->file($targetPath, [
        'Cache-Control' => 'public, max-age=31536000',
    ]);
})->where('path', '.*');
