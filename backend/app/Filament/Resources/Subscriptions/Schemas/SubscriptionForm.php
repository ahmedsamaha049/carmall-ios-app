<?php

namespace App\Filament\Resources\Subscriptions\Schemas;

use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Toggle;
use Filament\Forms\Components\TagsInput;
use Filament\Forms\Components\ColorPicker;
use Filament\Schemas\Schema;

class SubscriptionForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('name_ar')
                    ->label('اسم الباقة (بالعربية)')
                    ->placeholder('مثال: الباقة الذهبية')
                    ->required(),

                TextInput::make('name_en')
                    ->label('اسم الباقة (بالإنجليزية)')
                    ->placeholder('e.g. Gold Plan'),

                TextInput::make('slug')
                    ->label('المعرف الفريد (Slug)')
                    ->required()
                    ->unique(ignoreRecord: true),

                Select::make('account_type')
                    ->label('نوع الحساب المستهدف')
                    ->options([
                        'individual' => 'حسابات الأفراد (Individual)',
                        'showroom' => 'حسابات المعارض والشركات (Showroom VIP)',
                        'both' => 'متاح لجميع أنواع الحسابات',
                    ])
                    ->default('individual')
                    ->required(),

                TextInput::make('price')
                    ->label('السعر الحالي (د.ل)')
                    ->numeric()
                    ->prefix('د.ل')
                    ->required(),

                TextInput::make('original_price')
                    ->label('السعر قبل الخصم (اختياري)')
                    ->numeric()
                    ->prefix('د.ل'),

                TextInput::make('duration_days')
                    ->label('مدة صلاحية الباقة (بالأيام)')
                    ->numeric()
                    ->default(30)
                    ->required(),

                TextInput::make('max_ads')
                    ->label('حد الإعلانات الشهري (-1 = غير محدود)')
                    ->numeric()
                    ->default(5)
                    ->helperText('أدخل -1 للسماح بإعلانات غير محدودة طوال مدة الباقة')
                    ->required(),

                TextInput::make('max_auctions')
                    ->label('حد المزادات الشهري (-1 = غير محدود)')
                    ->numeric()
                    ->default(0)
                    ->helperText('0 = لا يسمح بمزادات، -1 = مزادات غير محدودة')
                    ->required(),

                TextInput::make('max_featured_ads')
                    ->label('عدد الإعلانات المميزة المثبتة (-1 = الكل مميز)')
                    ->numeric()
                    ->default(0)
                    ->helperText('تُثبّت تلقائياً في صدارة البحث والرئيسية')
                    ->required(),

                Toggle::make('grants_verified_badge')
                    ->label('منح شارة الحساب/المعرض الموثق تلقائياً')
                    ->default(false),

                TextInput::make('badge_text')
                    ->label('شارة التميز الإعلانية')
                    ->placeholder('مثال: الأكثر مبيعاً أو VIP المعارض'),

                Select::make('icon_name')
                    ->label('الأيقونة الرسمية للباقة')
                    ->options([
                        'shield' => 'درع الحماية (Shield)',
                        'star' => 'نجمة ذهبية (Star)',
                        'diamond' => 'ماسة سوبر (Diamond)',
                        'storefront' => 'معرض سيارات (Storefront VIP)',
                    ])
                    ->default('star'),

                ColorPicker::make('color_hex')
                    ->label('لون التمييز للباقة')
                    ->default('#FF6B00'),

                TagsInput::make('features')
                    ->label('قائمة مزايا الباقة (أدخل الميزة واضغط Enter)')
                    ->placeholder('أضف ميزة جديدة...')
                    ->suggestions([
                        'إضافة حتى 5 إعلانات سيارات شهرياً',
                        'إضافة حتى 20 إعلان سيارة شهرياً',
                        'إعلانات غير محدودة',
                        'شارة مستخدم موثق مميز على الحساب',
                        'إمكانية إنشاء مزاد مباشر شهرياً',
                        'لوحة تحكم إدارية كاملة',
                        'مدير حساب تنفيذي 24/7',
                    ]),

                Toggle::make('is_active')
                    ->label('تفعيل الباقة وعرضها للمستخدمين بالتطبيق')
                    ->default(true)
                    ->required(),

                Toggle::make('is_featured')
                    ->label('تمييز الباقة بإطار بارز (Recommended)')
                    ->default(false),

                TextInput::make('sort_order')
                    ->label('ترتيب العرض')
                    ->numeric()
                    ->default(1),
            ]);
    }
}
