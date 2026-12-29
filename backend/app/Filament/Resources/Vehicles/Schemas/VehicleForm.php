<?php

namespace App\Filament\Resources\Vehicles\Schemas;

use App\Models\Brand;
use App\Models\VehicleModel;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TagsInput;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Components\Grid;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class VehicleForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('معلومات الإعلان الأساسية')
                    ->schema([
                        TextInput::make('ad_title')
                            ->label('عنوان الإعلان')
                            ->placeholder('مثال: فورد موستانج GT 2024 بحالة ممتازة')
                            ->required()
                            ->columnSpanFull(),

                        Grid::make(3)->schema([
                            Select::make('category_id')
                                ->label('التصنيف')
                                ->relationship('category', 'name')
                                ->searchable()
                                ->preload()
                                ->required(),

                            Select::make('user_id')
                                ->label('المالك / المعلن')
                                ->relationship('user', 'name')
                                ->searchable()
                                ->nullable(),

                            Select::make('showroom_id')
                                ->label('المعرض (اختياري)')
                                ->relationship('showroom', 'name')
                                ->searchable()
                                ->nullable(),
                        ]),

                        Grid::make(3)->schema([
                            Select::make('make')
                                ->label('الماركة')
                                ->options(function (callable $get) {
                                    $options = Brand::where('is_active', true)->pluck('name', 'name')->toArray();
                                    $current = $get('make');
                                    if ($current && ! isset($options[$current])) {
                                        $options[$current] = $current;
                                    }
                                    return $options;
                                })
                                ->searchable()
                                ->live()
                                ->afterStateUpdated(fn (callable $set) => $set('model', null))
                                ->required(),

                            Select::make('model')
                                ->label('الموديل')
                                ->options(function (callable $get) {
                                    $options = [];
                                    $brandName = $get('make');
                                    if ($brandName) {
                                        $brand = Brand::where('name', $brandName)->first();
                                        if ($brand) {
                                            $options = VehicleModel::where('brand_id', $brand->id)->pluck('name', 'name')->toArray();
                                        }
                                    }
                                    $current = $get('model');
                                    if ($current && ! isset($options[$current])) {
                                        $options[$current] = $current;
                                    }
                                    return $options;
                                })
                                ->searchable()
                                ->required(),

                            TextInput::make('year')
                                ->label('سنة الصنع')
                                ->numeric()
                                ->default((int) date('Y'))
                                ->required(),
                        ]),

                        FileUpload::make('images')
                            ->label('صور المركبة (الصورة الأولى هي الغلاف الرئيسي)')
                            ->image()
                            ->multiple()
                            ->maxFiles(15)
                            ->disk('uploads')
                            ->directory('vehicles')
                            ->visibility('public')
                            ->reorderable()
                            ->openable()
                            ->downloadable()
                            ->columnSpanFull(),
                    ]),

                Section::make('الأسعار ونوع العرض')
                    ->schema([
                        Grid::make(4)->schema([
                            TextInput::make('price')
                                ->label('سعر البيع')
                                ->numeric()
                                ->required(),

                            Select::make('currency')
                                ->label('العملة')
                                ->options([
                                    'LYD' => 'دينار ليبي (د.ل)',
                                    'USD' => 'دولار أمريكي ($)',
                                    'EUR' => 'يورو (€)',
                                ])
                                ->default('LYD')
                                ->required(),

                            Toggle::make('is_for_rent')
                                ->label('متاحة للإيجار فقط؟')
                                ->live()
                                ->afterStateUpdated(fn (callable $set, $state) => $state ? $set('is_auction', false) : null),

                            Toggle::make('is_auction')
                                ->label('مخصصة للمزاد؟')
                                ->live()
                                ->afterStateUpdated(fn (callable $set, $state) => $state ? $set('is_for_rent', false) : null),
                        ]),

                        TextInput::make('daily_rent_price')
                            ->label('سعر الإيجار اليومي')
                            ->numeric()
                            ->prefix('LYD/يوم')
                            ->visible(fn (callable $get) => $get('is_for_rent')),

                        Select::make('status')
                            ->label('حالة الإعلان')
                            ->options([
                                'available' => 'متاح ونشط',
                                'approved' => 'معتمد',
                                'sold' => 'تم البيع',
                                'rented' => 'مؤجرة حالياً',
                                'pending' => 'قيد المراجعة',
                                'rejected' => 'مرفوض',
                            ])
                            ->default('available')
                            ->required(),
                    ]),

                Section::make('المواصفات الفنية والموقع')
                    ->schema([
                        Grid::make(4)->schema([
                            Select::make('condition')
                                ->label('الحالة')
                                ->options(['جديد' => 'جديد', 'مستعمل' => 'مستعمل'])
                                ->default('مستعمل'),
                            Select::make('body_type')
                                ->label('نوع الهيكل')
                                ->options([
                                    'سيدان' => 'سيدان',
                                    'دفع رباعي / SUV' => 'دفع رباعي / SUV',
                                    'كوبيه' => 'كوبيه',
                                    'هاتشباك' => 'هاتشباك',
                                    'بيك أب' => 'بيك أب',
                                ]),
                            Select::make('transmission')
                                ->label('ناقل الحركة')
                                ->options(['أوتوماتيك' => 'أوتوماتيك', 'يدوي / عادي' => 'يدوي / عادي'])
                                ->default('أوتوماتيك'),
                            Select::make('fuel_type')
                                ->label('نوع الوقود')
                                ->options(['بنزين' => 'بنزين', 'ديزل' => 'ديزل', 'هايبرد' => 'هايبرد', 'كهرباء' => 'كهرباء'])
                                ->default('بنزين'),
                        ]),
                        Grid::make(4)->schema([
                            TextInput::make('mileage')
                                ->label('المسافة المقطوعة (كم)')
                                ->numeric(),
                            TextInput::make('city')
                                ->label('المدينة')
                                ->default('طرابلس'),
                            TextInput::make('country')
                                ->label('الدولة')
                                ->default('ليبيا'),
                            TextInput::make('neighborhood')
                                ->label('المنطقة أو الحي')
                                ->placeholder('مثال: السياحية'),
                        ]),
                        Grid::make(4)->schema([
                            Select::make('main_category')
                                ->label('التصنيف الرئيسي')
                                ->options([
                                    'private_cars' => 'سيارات خاصة',
                                    'trucks' => 'شاحنات ونقل',
                                    'heavy_equipment' => 'معدات ثقيلة',
                                ])
                                ->nullable(),
                            TextInput::make('sub_category')
                                ->label('التصنيف الفرعي'),
                            TextInput::make('regional_specs')
                                ->label('المواصفات الإقليمية'),
                            TextInput::make('license_status')
                                ->label('حالة الترخيص'),
                        ]),
                        Grid::make(3)->schema([
                            TextInput::make('exterior_color')
                                ->label('اللون الخارجي'),
                            TextInput::make('interior_color')
                                ->label('اللون الداخلي'),
                            TextInput::make('engine_capacity')
                                ->label('سعة المحرك'),
                        ]),
                        Grid::make(3)->schema([
                            TagsInput::make('technical_features')
                                ->label('المميزات التقنية'),
                            TagsInput::make('external_features')
                                ->label('المميزات الخارجية'),
                            TagsInput::make('internal_features')
                                ->label('المميزات الداخلية'),
                        ]),
                        Textarea::make('description')
                            ->label('وصف وتفاصيل المركبة')
                            ->rows(4)
                            ->columnSpanFull(),
                        Textarea::make('rejection_reason')
                            ->label('سبب الرفض (إن وجد)')
                            ->rows(2)
                            ->visible(fn (callable $get) => $get('status') === 'rejected')
                            ->columnSpanFull(),
                    ]),

                Section::make('بيانات المعلن وخيارات الإعلان')
                    ->schema([
                        Grid::make(3)->schema([
                            TextInput::make('advertiser_info.name')
                                ->label('اسم المعلن'),
                            TextInput::make('advertiser_info.phone')
                                ->label('هاتف المعلن'),
                            TextInput::make('advertiser_info.price_option')
                                ->label('خيار السعر'),
                        ]),
                        Toggle::make('allow_similar_ads')
                            ->label('السماح بعرض الإعلانات المشابهة')
                            ->default(true),
                    ]),
            ]);
    }
}
