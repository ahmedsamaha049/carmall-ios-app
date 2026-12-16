<?php

namespace App\Filament\Resources\Brands\Schemas;

use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Schema;

class BrandForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('name')
                    ->label('اسم الماركة / الشركة المصنعة')
                    ->required(),
                Select::make('category_type')
                    ->label('قطاع وتصنيف الماركة')
                    ->options([
                        'cars' => 'سيارات خاصة',
                        'trucks' => 'شاحنات ونقل تجاري',
                        'heavy_equipment' => 'معدات وآلات ثقيلة وإنشائية',
                        'multi' => 'متعدد الاستخدام (سيارات وشاحنات)',
                    ])
                    ->default('cars')
                    ->required(),
                TextInput::make('icon')
                    ->label('مسار أو رابط الشعار الرسمي')
                    ->placeholder('images/brands/toyota.png'),
                TextInput::make('sort_order')
                    ->label('ترتيب الظهور (الأولوية)')
                    ->numeric()
                    ->default(0)
                    ->helperText('الماركات ذات الرقم الأصغر تظهر أولاً في قوائم التطبيق (مثال: 1 للأكثر تداولاً)')
                    ->required(),
                Toggle::make('is_active')
                    ->label('مفعلة وتظهر بالتطبيق')
                    ->default(true)
                    ->required(),
            ]);
    }
}
