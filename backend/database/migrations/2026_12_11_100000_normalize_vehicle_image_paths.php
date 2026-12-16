<?php

use App\Models\Vehicle;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('vehicles')) {
            return;
        }

        DB::table('vehicles')
            ->select(['id', 'images'])
            ->whereNotNull('images')
            ->orderBy('id')
            ->chunkById(200, function ($rows) {
                foreach ($rows as $row) {
                    $decoded = json_decode((string) $row->images, true);
                    if (! is_array($decoded)) {
                        continue;
                    }

                    $normalized = [];
                    foreach ($decoded as $item) {
                        if (! is_string($item)) {
                            continue;
                        }
                        $clean = Vehicle::normalizeImagePath($item);
                        if ($clean !== null && ! in_array($clean, $normalized, true)) {
                            $normalized[] = $clean;
                        }
                    }

                    $encoded = json_encode(array_values($normalized), JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
                    if ($encoded !== $row->images) {
                        DB::table('vehicles')->where('id', $row->id)->update(['images' => $encoded]);
                    }
                }
            });
    }

    public function down(): void
    {
        // لا حاجة للتراجع لأن المسارات النسبية متوافقة مع كلٍ من Filament والـ API
    }
};
