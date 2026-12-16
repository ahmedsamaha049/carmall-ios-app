<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\Category;
use App\Models\Brand;
use App\Models\VehicleModel;

class TrucksAndHeavyEquipmentSeeder extends Seeder
{
    /**
     * Run the database seeds.
     * Comprehensive real data for:
     * 1. Truck Categories & 15 Truck Manufacturers with real truck models.
     * 2. 33 Heavy Machinery / Road & Construction Equipment Categories.
     * 3. Heavy Equipment Manufacturers (Ammann, Bomag, Dynapac, Hamm, Caterpillar, Hitachi, Gehl, Wacker Neuson, Komatsu, JCB, Bobcat, Sany, XCMG, etc.)
     * 4. Linking Equipment Models to specific Equipment Types and Manufacturers.
     */
    public function run(): void
    {
        // ========================================================
        // 1. الفئات الرئيسية والفرعية في جدول categories
        // ========================================================

        // 1.1 فئة الشاحنات والنقل
        $trucksMain = Category::firstOrCreate(
            ['name' => 'شاحنات ونقل'],
            ['parent_id' => null, 'type' => 'trucks']
        );
        // Ensure type is updated if already existed
        $trucksMain->update(['type' => 'trucks']);

        $truckSubCategories = [
            'شاحنات القلاب',
            'شاحنات خلط الخرسانة',
            'شاحنات النقل الثقيل',
            'شاحنات هدم المباني',
            'قاطرة ومقطورة',
            'شاحنات تبريد ومجمدة',
            'شاحنات نقل خفيف وبيك أب',
            'حافلات ونقل ركاب',
            'سطحات وونش إنقاذ',
            'صهاريج مياه ووقود',
            'شاحنات كباشة ونفايات',
        ];

        foreach ($truckSubCategories as $subName) {
            Category::firstOrCreate(
                ['name' => $subName, 'parent_id' => $trucksMain->id],
                ['type' => 'trucks']
            );
        }

        // 1.2 فئة المعدات والآلات الثقيلة
        $heavyMain = Category::firstOrCreate(
            ['name' => 'معدات وآلات ثقيلة'],
            ['parent_id' => null, 'type' => 'heavy']
        );
        $heavyMain->update(['type' => 'heavy']);

        // القائمة الكاملة المحددة لجميع أنواع المعدات والآلات (33 نوعاً)
        $heavySubCategories = [
            'آلات تسوية الأراضي',
            'اسطوانات الدمك',
            'الحفارات',
            'الرافعة المقصية',
            'رافعة برجية',
            'رافعة شوكية',
            'رشاشات الأسفلت',
            'سخانات الأسفلت',
            'شاحنات القلاب',
            'شاحنات خلط الخرسانة',
            'شاحنات النقل الثقيل',
            'شاحنات هدم المباني',
            'شاهدات الحفر الأفقي',
            'شفرات الجرافات',
            'ضواغط الهواء',
            'طرقات الأسفلت',
            'طلمبات خرسانة',
            'عربات نقل المواد',
            'غلايات القطران',
            'فراكات الخرسانة',
            'فرادة الأسفلت',
            'فطاحل الحفر',
            'قاطعات الأسفلت',
            'مضخات المياه للموقع',
            'معدات حفر الأنفاق',
            'معدات رش الخرسانة',
            'مقاشط الطرق',
            'ممهدات الطرق',
            'موتوسير',
            'ميكسات الخرسانة',
            'نشارات الأسفلت',
            'هزازات الخرسانة',
            'وعدات اللحام الميداني',
        ];

        foreach ($heavySubCategories as $subName) {
            Category::firstOrCreate(
                ['name' => $subName, 'parent_id' => $heavyMain->id],
                ['type' => 'heavy']
            );
        }

        // ========================================================
        // 2. شركات وماركات الشاحنات (15 شركة محددة + أبرز المصنعين)
        // ========================================================
        $truckBrands = [
            [
                'name' => 'مرسيدس-بنز (شاحنات)',
                'slug' => 'mercedes-benz',
                'sort_order' => 1,
                'models' => ['أكتروس (Actros)', 'أروكس (Arocs)', 'أتيجو (Atego)', 'أكسور (Axor)', 'زيتروس (Zetros)', 'يونيموج (Unimog)']
            ],
            [
                'name' => 'مان (MAN)',
                'slug' => 'man',
                'sort_order' => 2,
                'models' => ['TGX', 'TGS', 'TGM', 'TGL', 'CLA', 'TGE']
            ],
            [
                'name' => 'سكانيا (Scania)',
                'slug' => 'scania',
                'sort_order' => 3,
                'models' => ['R-Series (R500 / R450)', 'G-Series', 'P-Series', 'S-Series (S730)', 'V8 Super']
            ],
            [
                'name' => 'فولفو شاحنات (Volvo Trucks)',
                'slug' => 'volvo-trucks',
                'sort_order' => 4,
                'models' => ['FH16', 'FH (FH 460 / FH 500)', 'FM', 'FMX', 'FL', 'FE']
            ],
            [
                'name' => 'إيسوزو (Isuzu)',
                'slug' => 'isuzu',
                'sort_order' => 5,
                'models' => ['NPR', 'NQR', 'NMR', 'FTR', 'FVR', 'FSR', 'Giga', 'Forward', 'D-Max']
            ],
            [
                'name' => 'إيفيكو (Iveco)',
                'slug' => 'iveco',
                'sort_order' => 6,
                'models' => ['ستراليس (Stralis)', 'تراكر (Trakker)', 'يورو كارغو (Eurocargo)', 'ديلي (Daily)', 'S-Way', 'T-Way']
            ],
            [
                'name' => 'رينو تراك (Renault Trucks)',
                'slug' => 'renault-trucks',
                'sort_order' => 7,
                'models' => ['T-High', 'K-Series', 'C-Series', 'D-Wide', 'Kerax', 'Premium', 'Midlum']
            ],
            [
                'name' => 'فوسو (Mitsubishi Fuso)',
                'slug' => 'fuso',
                'sort_order' => 8,
                'models' => ['كانتر (Canter)', 'فايتر (Fighter)', 'سوبر غريت (Super Great)', 'FJ', 'FZ']
            ],
            [
                'name' => 'هينو (Hino)',
                'slug' => 'hino',
                'sort_order' => 9,
                'models' => ['سلسلة 300 (Dutro)', 'سلسلة 500 (Ranger)', 'سلسلة 700 (Profia)', 'XL Series']
            ],
            [
                'name' => 'دونغفينغ (Dongfeng)',
                'slug' => 'dongfeng',
                'sort_order' => 10,
                'models' => ['تي كينغ (T-King)', 'كينغ ران (Kingrun)', 'كينغ لاند (Kingland)', 'Tianjin', 'KR', 'KL']
            ],
            [
                'name' => 'فاو (FAW)',
                'slug' => 'faw',
                'sort_order' => 11,
                'models' => ['J6P', 'Tiger V', 'Jiefang J6', 'J7', 'JH6', 'J5P']
            ],
            [
                'name' => 'جيه إم سي (JMC)',
                'slug' => 'jmc',
                'sort_order' => 12,
                'models' => ['كارينغ (Carrying)', 'كونكير (Conquer)', 'فيغوس (Vigus)', 'جراند أفينيو']
            ],
            [
                'name' => 'تاتا دايو (Tata Daewoo)',
                'slug' => 'tata-daewoo',
                'sort_order' => 13,
                'models' => ['نوفوس (Novus)', 'بريما (Prima)', 'ماكسيموس (Maximus)', 'ديكسين (DEXEN)']
            ],
            [
                'name' => 'وسترن ستار (Western Star)',
                'slug' => 'western-star',
                'sort_order' => 14,
                'models' => ['49X', '57X', '47X', '4900', '6900 XD']
            ],
            [
                'name' => 'يوتونغ (Yutong)',
                'slug' => 'yutong',
                'sort_order' => 15,
                'models' => ['ZK6122 (حافلة)', 'U12', 'TC12', 'ZK6129', 'ZK6858', 'شاحنة تعدين YTK']
            ],
            [
                'name' => 'شكمان (Shacman)',
                'slug' => 'shacman',
                'sort_order' => 16,
                'models' => ['F3000', 'X3000', 'M3000', 'H3000']
            ],
            [
                'name' => 'سينوتراك / هاوو (Sinotruk / Howo)',
                'slug' => 'sinotruk-howo',
                'sort_order' => 17,
                'models' => ['HOWO A7', 'HOWO T7H', 'HOWO 371', 'HOWO TX']
            ],
            [
                'name' => 'ماك (Mack Trucks)',
                'slug' => 'mack',
                'sort_order' => 18,
                'models' => ['Granite', 'Anthem', 'Pinnacle', 'TerraPro']
            ]
        ];

        foreach ($truckBrands as $tData) {
            $brand = Brand::updateOrCreate(
                ['name' => $tData['name']],
                [
                    'icon' => 'images/brands/' . $tData['slug'] . '.png',
                    'sort_order' => $tData['sort_order'],
                    'category_type' => 'trucks',
                    'is_active' => true,
                ]
            );

            foreach ($tData['models'] as $mName) {
                VehicleModel::firstOrCreate([
                    'brand_id' => $brand->id,
                    'name' => $mName,
                ], [
                    'equipment_type' => null,
                    'is_active' => true,
                ]);
            }
        }

        // ========================================================
        // 3. شركات ومصنعي المعدات والآلات الثقيلة + الموديلات المرتبطة بنوع المعدة
        // ========================================================
        $heavyManufacturers = [
            [
                'name' => 'كاتربيلر (Caterpillar)',
                'slug' => 'caterpillar',
                'sort_order' => 1,
                'equipment_items' => [
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['CS56B', 'CB24B', 'CS74B', 'CP56B', 'CB10', 'CS11 GC']],
                    ['equipment_type' => 'الحفارات', 'models' => ['CAT 320', 'CAT 325D', 'CAT 330', 'CAT 336', 'CAT 349', 'CAT 312']],
                    ['equipment_type' => 'آلات تسوية الأراضي', 'models' => ['140K', '140M', '160K', '120 GC']],
                    ['equipment_type' => 'ممهدات الطرق', 'models' => ['140K Grader', '140M3 Grader', '160M']],
                    ['equipment_type' => 'شفرات الجرافات', 'models' => ['D6R', 'D8R', 'D9R', 'D10T', 'D7R']],
                    ['equipment_type' => 'شاحنات القلاب', 'models' => ['725', '730', '740 GC', '777G']],
                    ['equipment_type' => 'مقاشط الطرق', 'models' => ['PM620', 'PM312', 'PM822']],
                    ['equipment_type' => 'فرادة الأسفلت', 'models' => ['AP500F', 'AP655F', 'AP1055F']],
                ]
            ],
            [
                'name' => 'بومباغ (Bomag)',
                'slug' => 'bomag',
                'sort_order' => 2,
                'equipment_items' => [
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['BW 211 D-5', 'BW 120 AD-5', 'BW 161 AD-4', 'BW 213 D-5', 'BW 219 D-5', 'BW 24 RH (مطاطية)']],
                    ['equipment_type' => 'مقاشط الطرق', 'models' => ['BM 1200/35', 'BM 2000/60']],
                    ['equipment_type' => 'فرادة الأسفلت', 'models' => ['BF 300 C', 'BF 800 C', 'BF 700 C']],
                    ['equipment_type' => 'طرقات الأسفلت', 'models' => ['BT 65', 'BPR 35/60', 'BPR 50/55']],
                ]
            ],
            [
                'name' => 'هام (Hamm)',
                'slug' => 'hamm',
                'sort_order' => 3,
                'equipment_items' => [
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['3411', 'HD 12 VV', 'HD+ 90i', 'GRW 280 (مطاطية)', 'HD 14 VV', '3520', 'HD 8 VV']],
                    ['equipment_type' => 'طرقات الأسفلت', 'models' => ['H 11i', 'H 13i', '311D']],
                ]
            ],
            [
                'name' => 'ديناباك (Dynapac)',
                'slug' => 'dynapac',
                'sort_order' => 4,
                'equipment_items' => [
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['CA250D', 'CC1200', 'CA300D', 'CA3500D', 'CC4200', 'CA150']],
                    ['equipment_type' => 'فرادة الأسفلت', 'models' => ['F1000W', 'SD2500CS', 'SD1800W']],
                    ['equipment_type' => 'مقاشط الطرق', 'models' => ['PL500', 'PL1000']],
                ]
            ],
            [
                'name' => 'أمان (Ammann)',
                'slug' => 'ammann',
                'sort_order' => 5,
                'equipment_items' => [
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['ARX 26', 'ASC 110', 'ARS 130', 'ARX 45', 'AV 95', 'ASC 150']],
                    ['equipment_type' => 'فرادة الأسفلت', 'models' => ['AFT 400', 'AFT 700']],
                    ['equipment_type' => 'طرقات الأسفلت', 'models' => ['ACR 68', 'APF 15/40', 'APR 30/50']],
                ]
            ],
            [
                'name' => 'ساكاي (Sakai)',
                'slug' => 'sakai',
                'sort_order' => 6,
                'equipment_items' => [
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['SV525D', 'TW504', 'SW850', 'GW750 (مطاطية)', 'SV512', 'SW354']],
                    ['equipment_type' => 'طرقات الأسفلت', 'models' => ['PC800', 'RS65']],
                ]
            ],
            [
                'name' => 'هيتاشي (Hitachi)',
                'slug' => 'hitachi',
                'sort_order' => 7,
                'equipment_items' => [
                    ['equipment_type' => 'الحفارات', 'models' => ['ZX200-5G', 'ZX240', 'ZX330', 'ZX470', 'ZX870', 'ZX130']],
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['ZC125M', 'ZC50C', 'ZC35C']],
                    ['equipment_type' => 'شاحنات القلاب', 'models' => ['EH1100', 'EH1700']],
                ]
            ],
            [
                'name' => 'جيل (Gehl)',
                'slug' => 'gehl',
                'sort_order' => 8,
                'equipment_items' => [
                    ['equipment_type' => 'رافعة شوكية', 'models' => ['TX 40', 'TX 50', 'DL Series']],
                    ['equipment_type' => 'عربات نقل المواد', 'models' => ['R190', 'R220', 'V270', 'V330', 'AL 650']],
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['Compact Rollers Series']],
                ]
            ],
            [
                'name' => 'وكروسون / فاكر نيوسون (Wacker Neuson)',
                'slug' => 'wacker-neuson',
                'sort_order' => 9,
                'equipment_items' => [
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['RD 18', 'RD 27', 'RD 45', 'RC 70', 'RT 82 (دمك خنادق)']],
                    ['equipment_type' => 'طرقات الأسفلت', 'models' => ['DPU 6555', 'DPU 110', 'WP 1550']],
                    ['equipment_type' => 'هزازات الخرسانة', 'models' => ['IRFU 38', 'IRFU 45', 'IRFU 57', 'HMS Series']],
                    ['equipment_type' => 'فراكات الخرسانة', 'models' => ['CT 36', 'CT 48', 'CRT 48']],
                    ['equipment_type' => 'ضواغط الهواء', 'models' => ['Wacker Portable Comp 70']],
                    ['equipment_type' => 'مضخات المياه للموقع', 'models' => ['PG 2', 'PG 3', 'PTS 4']],
                    ['equipment_type' => 'قاطعات الأسفلت', 'models' => ['BFS 1345', 'BTS 635']],
                    ['equipment_type' => 'وعدات اللحام الميداني', 'models' => ['Wacker Welder 200A']],
                ]
            ],
            [
                'name' => 'كوماتسو (Komatsu)',
                'slug' => 'komatsu',
                'sort_order' => 10,
                'equipment_items' => [
                    ['equipment_type' => 'الحفارات', 'models' => ['PC200-8', 'PC220', 'PC300', 'PC400', 'PC800', 'PC130']],
                    ['equipment_type' => 'شفرات الجرافات', 'models' => ['D155A', 'D275A', 'D375A', 'D65EX', 'D85EX']],
                    ['equipment_type' => 'آلات تسوية الأراضي', 'models' => ['GD655', 'GD705', 'GD535']],
                    ['equipment_type' => 'ممهدات الطرق', 'models' => ['GD655-5', 'GD705-5']],
                    ['equipment_type' => 'شاحنات القلاب', 'models' => ['HD465', 'HD785', 'HM400 (مفصلي)']],
                ]
            ],
            [
                'name' => 'جي سي بي (JCB)',
                'slug' => 'jcb',
                'sort_order' => 11,
                'equipment_items' => [
                    ['equipment_type' => 'الحفارات', 'models' => ['JS205', 'JS220', 'JS305', 'JS380', '8085 Mini']],
                    ['equipment_type' => 'الرافعة المقصية', 'models' => ['S1930E', 'S2632E', 'S4046E']],
                    ['equipment_type' => 'رافعة شوكية', 'models' => ['Loadall 531-70', '540-170', '535-95', 'Teletruk 30G']],
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['VMT 860', 'VM 117', 'VMT 380']],
                ]
            ],
            [
                'name' => 'بوبكات (Bobcat)',
                'slug' => 'bobcat',
                'sort_order' => 12,
                'equipment_items' => [
                    ['equipment_type' => 'عربات نقل المواد', 'models' => ['S450', 'S530', 'S570', 'S650', 'S770', 'T590 Track']],
                    ['equipment_type' => 'الحفارات', 'models' => ['E20', 'E35', 'E50', 'E85']],
                    ['equipment_type' => 'رافعة شوكية', 'models' => ['TL38.70', 'T40.180SLP']],
                    ['equipment_type' => 'شفرات الجرافات', 'models' => ['Bobcat Dozer Blade Kit']],
                ]
            ],
            [
                'name' => 'ساني (SANY)',
                'slug' => 'sany',
                'sort_order' => 13,
                'equipment_items' => [
                    ['equipment_type' => 'الحفارات', 'models' => ['SY215C', 'SY365H', 'SY500H', 'SY75C', 'SY135C']],
                    ['equipment_type' => 'طلمبات خرسانة', 'models' => ['Sany 49m Boom', 'Sany 56m Boom', 'Sany 66m Boom', 'HBT80 Trailer']],
                    ['equipment_type' => 'رافعة برجية', 'models' => ['STC500', 'STC750', 'SAC2500', 'SCC1000A']],
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['SSR120C', 'SSR200AC']],
                    ['equipment_type' => 'فرادة الأسفلت', 'models' => ['SSP90C', 'SSP120C']],
                    ['equipment_type' => 'ممهدات الطرق', 'models' => ['SMG200C']],
                ]
            ],
            [
                'name' => 'إكس سي إم جي (XCMG)',
                'slug' => 'xcmg',
                'sort_order' => 14,
                'equipment_items' => [
                    ['equipment_type' => 'رافعة برجية', 'models' => ['QY50K', 'QY70K', 'XCT100', 'XCA220', 'XGT8020']],
                    ['equipment_type' => 'الحفارات', 'models' => ['XE215C', 'XE370D', 'XE490D']],
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['XS123', 'XS203', 'XP263 (مطاطية)']],
                    ['equipment_type' => 'ممهدات الطرق', 'models' => ['GR215', 'GR180']],
                    ['equipment_type' => 'طلمبات خرسانة', 'models' => ['HB58K', 'HB62K']],
                ]
            ],
            [
                'name' => 'دوسان / ديفيلون (Doosan / Develon)',
                'slug' => 'doosan',
                'sort_order' => 15,
                'equipment_items' => [
                    ['equipment_type' => 'الحفارات', 'models' => ['DX225LCA', 'DX300LCA', 'DX340LCA', 'DX520LCA', 'DX140LC']],
                    ['equipment_type' => 'عربات نقل المواد', 'models' => ['DA30 (مفصلي)', 'DA40']],
                ]
            ],
            [
                'name' => 'هيونداي للصناعات الثقيلة (Hyundai Construction)',
                'slug' => 'hyundai-heavy',
                'sort_order' => 16,
                'equipment_items' => [
                    ['equipment_type' => 'الحفارات', 'models' => ['R210-7', 'R220LC-9', 'R300LC-9', 'HX220L', 'HX380L', 'R520LC-9']],
                    ['equipment_type' => 'عربات نقل المواد', 'models' => ['HL760-9', 'HL770-9', 'HL780-9']],
                ]
            ],
            [
                'name' => 'ليبهر (Liebherr)',
                'slug' => 'liebherr',
                'sort_order' => 17,
                'equipment_items' => [
                    ['equipment_type' => 'رافعة برجية', 'models' => ['LTM 1100-4.2', 'LTM 1250-5.1', 'LTM 1500', '150 EC-B', '280 EC-H']],
                    ['equipment_type' => 'الحفارات', 'models' => ['R 920', 'R 934', 'R 944', 'R 960']],
                    ['equipment_type' => 'شاحنات خلط الخرسانة', 'models' => ['HTM 905', 'HTM 1004']],
                ]
            ],
            [
                'name' => 'تادانو (Tadano)',
                'slug' => 'tadano',
                'sort_order' => 18,
                'equipment_items' => [
                    ['equipment_type' => 'رافعة برجية', 'models' => ['GR-500EX', 'GR-700EX', 'GR-1000EX', 'ATF 100G', 'ATF 220G']],
                ]
            ],
            [
                'name' => 'فولفو للمعدات (Volvo CE)',
                'slug' => 'volvo-ce',
                'sort_order' => 19,
                'equipment_items' => [
                    ['equipment_type' => 'الحفارات', 'models' => ['EC210D', 'EC290B', 'EC380D', 'EC480D', 'EC750D']],
                    ['equipment_type' => 'شاحنات النقل الثقيل', 'models' => ['A35G', 'A40G', 'A45G (شاحنات مفصلية)']],
                    ['equipment_type' => 'فرادة الأسفلت', 'models' => ['P6820D', 'P7820D']],
                    ['equipment_type' => 'اسطوانات الدمك', 'models' => ['SD110B', 'DD105']],
                ]
            ],
            [
                'name' => 'كوبيلكو (Kobelco)',
                'slug' => 'kobelco',
                'sort_order' => 20,
                'equipment_items' => [
                    ['equipment_type' => 'الحفارات', 'models' => ['SK210-8', 'SK260', 'SK350', 'SK500', 'SK850']],
                    ['equipment_type' => 'رافعة برجية', 'models' => ['CKE800G', 'CKE1350G']],
                ]
            ],
            [
                'name' => 'جينيك / تيركس (Genie / Terex)',
                'slug' => 'genie-terex',
                'sort_order' => 21,
                'equipment_items' => [
                    ['equipment_type' => 'الرافعة المقصية', 'models' => ['Genie GS-1930', 'GS-2646', 'GS-3246', 'GS-4047']],
                    ['equipment_type' => 'رافعة برجية', 'models' => ['Terex Demag AC 100', 'AC 250']],
                ]
            ],
            [
                'name' => 'أطلس كوبكو (Atlas Copco)',
                'slug' => 'atlas-copco',
                'sort_order' => 22,
                'equipment_items' => [
                    ['equipment_type' => 'ضواغط الهواء', 'models' => ['XAHS 186', 'XATS 156', 'XAS 88', 'XAVS 650', 'XRVS 1000']],
                    ['equipment_type' => 'طرقات الأسفلت', 'models' => ['Cobra Pro', 'TEX 280']],
                    ['equipment_type' => 'مضخات المياه للموقع', 'models' => ['WEDA 50', 'WEDA 60']],
                ]
            ],
            [
                'name' => 'بوتزمايستر (Putzmeister)',
                'slug' => 'putzmeister',
                'sort_order' => 23,
                'equipment_items' => [
                    ['equipment_type' => 'طلمبات خرسانة', 'models' => ['Putzmeister BSF 36-4', 'BSF 42-5', 'BSF 56-5', 'BSA 1409 D (أرضية)']],
                    ['equipment_type' => 'معدات رش الخرسانة', 'models' => ['Wetkret 4', 'Sika-PM 500']],
                ]
            ],
            [
                'name' => 'شورينج (Schwing Stetter)',
                'slug' => 'schwing',
                'sort_order' => 24,
                'equipment_items' => [
                    ['equipment_type' => 'طلمبات خرسانة', 'models' => ['Schwing S 36 X', 'S 43 SX', 'S 58 SX', 'SP 2800']],
                    ['equipment_type' => 'شاحنات خلط الخرسانة', 'models' => ['Stetter AM 9 FHC', 'AM 10 FHC']],
                ]
            ],
            [
                'name' => 'فيرمير (Vermeer)',
                'slug' => 'vermeer',
                'sort_order' => 25,
                'equipment_items' => [
                    ['equipment_type' => 'شاهدات الحفر الأفقي', 'models' => ['D24x40 Series III', 'D36x50', 'D100x140']],
                    ['equipment_type' => 'فطاحل الحفر', 'models' => ['Vermeer Pile Driver PD10', 'BP1000']],
                ]
            ],
            [
                'name' => 'ديتش ويتش (Ditch Witch)',
                'slug' => 'ditch-witch',
                'sort_order' => 26,
                'equipment_items' => [
                    ['equipment_type' => 'شاهدات الحفر الأفقي', 'models' => ['JT20', 'JT25', 'JT60 All Terrain']],
                    ['equipment_type' => 'فطاحل الحفر', 'models' => ['SK1550', 'SK3000']],
                ]
            ],
            [
                'name' => 'كايسر كومبريسورز (Kaeser)',
                'slug' => 'kaeser',
                'sort_order' => 27,
                'equipment_items' => [
                    ['equipment_type' => 'ضواغط الهواء', 'models' => ['Mobilair M50', 'M82', 'M130', 'M250']],
                ]
            ],
            [
                'name' => 'هوسكفارنا للإنشاءات (Husqvarna)',
                'slug' => 'husqvarna',
                'sort_order' => 28,
                'equipment_items' => [
                    ['equipment_type' => 'قاطعات الأسفلت', 'models' => ['FS 400 LV', 'FS 5000 D', 'K 770 Power Cutter']],
                    ['equipment_type' => 'نشارات الأسفلت', 'models' => ['Soff-Cut 4200', 'Soff-Cut 150']],
                    ['equipment_type' => 'موتوسير', 'models' => ['K 970 Chain', 'K 1270']],
                    ['equipment_type' => 'فراكات الخرسانة', 'models' => ['BG 375', 'BG 475']],
                    ['equipment_type' => 'هزازات الخرسانة', 'models' => ['Smart 48', 'Smart 56', 'AY 47']],
                ]
            ],
            [
                'name' => 'لينكولن إلكتريك (Lincoln Electric)',
                'slug' => 'lincoln-electric',
                'sort_order' => 29,
                'equipment_items' => [
                    ['equipment_type' => 'وعدات اللحام الميداني', 'models' => ['Ranger 305 D', 'Vantage 500', 'Classic 300D']],
                ]
            ],
            [
                'name' => 'ميلر ويلدرز (Miller)',
                'slug' => 'miller',
                'sort_order' => 30,
                'equipment_items' => [
                    ['equipment_type' => 'وعدات اللحام الميداني', 'models' => ['Bobcat 250 Diesel', 'Trailblazer 325', 'Big Blue 500 Pro']],
                ]
            ]
        ];

        foreach ($heavyManufacturers as $hData) {
            $brand = Brand::updateOrCreate(
                ['name' => $hData['name']],
                [
                    'icon' => 'images/brands/' . $hData['slug'] . '.png',
                    'sort_order' => $hData['sort_order'],
                    'category_type' => 'heavy_equipment',
                    'is_active' => true,
                ]
            );

            foreach ($hData['equipment_items'] as $item) {
                $eqType = $item['equipment_type'];
                foreach ($item['models'] as $mName) {
                    VehicleModel::updateOrCreate([
                        'brand_id' => $brand->id,
                        'name' => $mName,
                        'equipment_type' => $eqType,
                    ], [
                        'is_active' => true,
                    ]);
                }
            }
        }
    }
}

