<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class MediaController extends Controller
{
    /**
     * توحيد public/uploads كمسار أساسي أول للرفع والقراءة (متوافق 100% مع Filament وHostinger)
     */
    public function upload(Request $request)
    {
        $request->validate([
            'images' => 'required_without:image|array|max:15',
            'images.*' => 'image|mimes:jpeg,png,jpg,webp,heic,heif|max:8192',
            'image' => 'required_without:images|image|mimes:jpeg,png,jpg,webp,heic,heif|max:8192',
            'folder' => 'nullable|string|in:vehicles,auctions,rentals,offers,avatars,receipts',
        ]);

        $folder = $request->input('folder', 'vehicles');
        $shouldWatermark = in_array($folder, ['vehicles', 'auctions', 'rentals', 'offers'], true);
        $paths = [];
        $urls = [];

        $files = [];
        if ($request->hasFile('images')) {
            $files = $request->file('images');
        } elseif ($request->hasFile('image')) {
            $files = [$request->file('image')];
        }

        foreach ($files as $file) {
            if ($shouldWatermark && $this->canApplyWatermark()) {
                $watermarkedPath = $this->storeWithWatermark($file->getRealPath(), $folder);
                if ($watermarkedPath !== null) {
                    static::syncToPublicUploads($watermarkedPath);
                    $paths[] = $watermarkedPath;
                    $urls[] = static::buildPublicUrl($watermarkedPath, time());
                    continue;
                }
            }

            // الحفظ المباشر في public/uploads عبر القرص الموحد uploads (ونُسخ احتياطي اختياري إلى public)
            $path = $file->store($folder, 'uploads');
            static::syncFromUploadsToPublic($path);
            $paths[] = $path;
            $urls[] = static::buildPublicUrl($path, time());
        }

        return response()->json([
            'status' => 'success',
            'paths' => $paths,
            'urls' => $urls,
        ], 201);
    }

    /**
     * بناء رابط صورة عام مضمون العمل على الاستضافة المشتركة (بدون امتداد .jpg في المسار لمنع اعتراض LiteSpeed)
     */
    public static function buildPublicUrl(?string $relativePath, $version = null): string
    {
        if (! $relativePath) {
            return '';
        }
        $clean = ltrim(str_replace('\\', '/', $relativePath), '/');
        if (str_starts_with($clean, 'http://') || str_starts_with($clean, 'https://')) {
            return $clean;
        }
        $url = url('api/media-stream') . '?path=' . rawurlencode($clean);
        if ($version !== null && $version !== '') {
            $url .= '&v=' . rawurlencode((string) $version);
        }
        return $url;
    }

    /**
     * نسخ متزامن من storage/app/public إلى public/uploads لتفادي قيود symlink على Hostinger
     */
    public static function syncToPublicUploads(?string $relativePath): void
    {
        if (! $relativePath) {
            return;
        }
        $clean = ltrim(str_replace('\\', '/', $relativePath), '/');
        if ($clean === '' || str_contains($clean, '..') || str_starts_with($clean, 'http://') || str_starts_with($clean, 'https://')) {
            return;
        }

        try {
            $source = Storage::disk('public')->path($clean);
            if (! is_file($source)) {
                return;
            }
            $dest = public_path('uploads/' . $clean);
            $destDir = dirname($dest);
            if (! is_dir($destDir)) {
                @mkdir($destDir, 0755, true);
            }
            if (! is_file($dest) || @filemtime($source) > @filemtime($dest) || @filesize($source) !== @filesize($dest)) {
                @copy($source, $dest);
            }
        } catch (\Throwable $e) {
            // لا نوقف الحفظ في حال وجود قيد أذونات مؤقت
        }
    }

    /**
     * مزامنة عكسية اختيارية من public/uploads إلى storage/app/public عند رفع التطبيق
     */
    public static function syncFromUploadsToPublic(?string $relativePath): void
    {
        if (! $relativePath) {
            return;
        }
        $clean = ltrim(str_replace('\\', '/', $relativePath), '/');
        if ($clean === '' || str_contains($clean, '..') || str_starts_with($clean, 'http://') || str_starts_with($clean, 'https://')) {
            return;
        }

        try {
            $source = public_path('uploads/' . $clean);
            if (! is_file($source)) {
                return;
            }
            $dest = Storage::disk('public')->path($clean);
            $destDir = dirname($dest);
            if (! is_dir($destDir)) {
                @mkdir($destDir, 0755, true);
            }
            if (! is_file($dest) || @filemtime($source) > @filemtime($dest) || @filesize($source) !== @filesize($dest)) {
                @copy($source, $dest);
            }
        } catch (\Throwable $e) {
            // لا نوقف الحفظ في حال وجود قيد أذونات مؤقت
        }
    }

    /**
     * بث الصورة عبر query string (?path=...) لتجاوز اعتراض خادم الويب لامتدادات الصور في مسارات API
     */
    public function stream(Request $request)
    {
        $path = (string) $request->query('path', '');
        return $this->serve($path);
    }

    /**
     * خدمة الصور مباشرة عبر PHP مع أولوية لـ public/uploads ثم fallback إلى storage/app/public
     */
    public function serve(string $path)
    {
        $cleanPath = ltrim(str_replace('\\', '/', $path), '/');
        if ($cleanPath === '' || str_contains($cleanPath, '..')) {
            abort(404);
        }

        // 1. الأولوية لـ public/uploads (المسار الموحد للوحة التحكم Filament ورفع التطبيق)
        $uploadsDir = public_path('uploads');
        if (! is_dir($uploadsDir)) {
            @mkdir($uploadsDir, 0755, true);
        }
        $uploadsBase = realpath($uploadsDir);
        $uploadsTarget = $uploadsBase ? realpath($uploadsBase . DIRECTORY_SEPARATOR . $cleanPath) : false;
        if ($uploadsBase && $uploadsTarget && str_starts_with($uploadsTarget, $uploadsBase . DIRECTORY_SEPARATOR) && is_file($uploadsTarget)) {
            return response()->file($uploadsTarget, [
                'Cache-Control' => 'public, max-age=31536000',
            ]);
        }

        // 2. Fallback للصور القديمة داخل storage/app/public
        $baseDir = realpath(Storage::disk('public')->path(''));
        $targetPath = $baseDir ? realpath($baseDir . DIRECTORY_SEPARATOR . $cleanPath) : false;
        if ($baseDir && $targetPath && str_starts_with($targetPath, $baseDir . DIRECTORY_SEPARATOR) && is_file($targetPath)) {
            return response()->file($targetPath, [
                'Cache-Control' => 'public, max-age=31536000',
            ]);
        }

        abort(404);
    }

    protected function canApplyWatermark(): bool
    {
        return extension_loaded('gd')
            && function_exists('imagecreatefromstring')
            && is_file(public_path('images/logo.png'));
    }

    protected function storeWithWatermark(string $sourcePath, string $folder): ?string
    {
        try {
            $raw = @file_get_contents($sourcePath);
            if (! $raw) {
                return null;
            }

            $base = @imagecreatefromstring($raw);
            $logo = @imagecreatefrompng(public_path('images/logo.png'));
            if (! $base || ! $logo) {
                if ($base) {
                    imagedestroy($base);
                }
                if ($logo) {
                    imagedestroy($logo);
                }
                return null;
            }

            $imgW = imagesx($base);
            $imgH = imagesy($base);
            $logoW = imagesx($logo);
            $logoH = imagesy($logo);

            // تصغير الشعار ليصبح بحجم 18% من عرض الصورة مع الحفاظ على التناسب
            $targetW = max(72, (int) round($imgW * 0.18));
            $targetH = (int) round($targetW * ($logoH / max(1, $logoW)));

            $resizedLogo = imagecreatetruecolor($targetW, $targetH);
            imagealphablending($resizedLogo, false);
            imagesavealpha($resizedLogo, true);
            $transparent = imagecolorallocatealpha($resizedLogo, 0, 0, 0, 127);
            imagefill($resizedLogo, 0, 0, $transparent);
            imagecopyresampled($resizedLogo, $logo, 0, 0, 0, 0, $targetW, $targetH, $logoW, $logoH);

            // تطبيق شفافية أنيقة (35%) على شعار العلامة المائية
            imagealphablending($base, true);
            $margin = max(14, (int) round($imgW * 0.025));
            $destX = max(0, $imgW - $targetW - $margin);
            $destY = max(0, $imgH - $targetH - $margin);

            for ($y = 0; $y < $targetH; $y++) {
                for ($x = 0; $x < $targetW; $x++) {
                    $rgba = imagecolorat($resizedLogo, $x, $y);
                    $alpha = ($rgba >> 24) & 0x7F;
                    if ($alpha >= 120) {
                        continue;
                    }
                    // دمج الشفافية الأصلية مع شفافية 35%
                    $newAlpha = min(127, (int) round($alpha + (127 - $alpha) * 0.65));
                    $r = ($rgba >> 16) & 0xFF;
                    $g = ($rgba >> 8) & 0xFF;
                    $b = $rgba & 0xFF;
                    $col = imagecolorallocatealpha($base, $r, $g, $b, $newAlpha);
                    imagesetpixel($base, $destX + $x, $destY + $y, $col);
                }
            }

            $filename = $folder . '/' . Str::random(32) . '.jpg';
            ob_start();
            imagejpeg($base, null, 86);
            $jpegData = ob_get_clean();

            imagedestroy($resizedLogo);
            imagedestroy($logo);
            imagedestroy($base);

            if (! $jpegData) {
                return null;
            }

            Storage::disk('public')->put($filename, $jpegData);
            return $filename;
        } catch (\Throwable $e) {
            return null;
        }
    }
}
