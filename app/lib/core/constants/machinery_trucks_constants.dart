/// ثوابت الشاحنات والمعدات والآلات الثقيلة للبناء والطرق
/// توفر دعماً كاملاً للأوفلاين وتكامل سلس مع قاعدة البيانات
class MachineryTrucksConstants {
  // ========================================================
  // 1. شركات ومصنعي الشاحنات (15 شركة رئيسية + كبرى الشركات)
  // ========================================================
  static const List<String> truckBrands = [
    'مرسيدس-بنز (شاحنات)',
    'مان (MAN)',
    'سكانيا (Scania)',
    'فولفو شاحنات (Volvo Trucks)',
    'إيسوزو (Isuzu)',
    'إيفيكو (Iveco)',
    'رينو تراك (Renault Trucks)',
    'فوسو (Mitsubishi Fuso)',
    'هينو (Hino)',
    'دونغفينغ (Dongfeng)',
    'فاو (FAW)',
    'جيه إم سي (JMC)',
    'تاتا دايو (Tata Daewoo)',
    'وسترن ستار (Western Star)',
    'يوتونغ (Yutong)',
    'شكمان (Shacman)',
    'سينوتراك / هاوو (Sinotruk / Howo)',
    'ماك (Mack Trucks)',
  ];

  // أنواع وهياكل الشاحنات
  static const List<String> truckSubCategories = [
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

  // موديلات كل شركة شاحنات
  static const Map<String, List<String>> truckBrandModelsMap = {
    'مرسيدس-بنز (شاحنات)': [
      'أكتروس (Actros)',
      'أروكس (Arocs)',
      'أتيجو (Atego)',
      'أكسور (Axor)',
      'زيتروس (Zetros)',
      'يونيموج (Unimog)',
    ],
    'مان (MAN)': [
      'TGX',
      'TGS',
      'TGM',
      'TGL',
      'CLA',
      'TGE',
    ],
    'سكانيا (Scania)': [
      'R-Series (R500 / R450)',
      'G-Series',
      'P-Series',
      'S-Series (S730)',
      'V8 Super',
    ],
    'فولفو شاحنات (Volvo Trucks)': [
      'FH16',
      'FH (FH 460 / FH 500)',
      'FM',
      'FMX',
      'FL',
      'FE',
    ],
    'إيسوزو (Isuzu)': [
      'NPR',
      'NQR',
      'NMR',
      'FTR',
      'FVR',
      'FSR',
      'Giga',
      'Forward',
      'D-Max',
    ],
    'إيفيكو (Iveco)': [
      'ستراليس (Stralis)',
      'تراكر (Trakker)',
      'يورو كارغو (Eurocargo)',
      'ديلي (Daily)',
      'S-Way',
      'T-Way',
    ],
    'رينو تراك (Renault Trucks)': [
      'T-High',
      'K-Series',
      'C-Series',
      'D-Wide',
      'Kerax',
      'Premium',
      'Midlum',
    ],
    'فوسو (Mitsubishi Fuso)': [
      'كانتر (Canter)',
      'فايتر (Fighter)',
      'سوبر غريت (Super Great)',
      'FJ',
      'FZ',
    ],
    'هينو (Hino)': [
      'سلسلة 300 (Dutro)',
      'سلسلة 500 (Ranger)',
      'سلسلة 700 (Profia)',
      'XL Series',
    ],
    'دونغفينغ (Dongfeng)': [
      'تي كينغ (T-King)',
      'كينغ ران (Kingrun)',
      'كينغ لاند (Kingland)',
      'Tianjin',
      'KR',
      'KL',
    ],
    'فاو (FAW)': [
      'J6P',
      'Tiger V',
      'Jiefang J6',
      'J7',
      'JH6',
      'J5P',
    ],
    'جيه إم سي (JMC)': [
      'كارينغ (Carrying)',
      'كونكير (Conquer)',
      'فيغوس (Vigus)',
      'جراند أفينيو',
    ],
    'تاتا دايو (Tata Daewoo)': [
      'نوفوس (Novus)',
      'بريما (Prima)',
      'ماكسيموس (Maximus)',
      'ديكسين (DEXEN)',
    ],
    'وسترن ستار (Western Star)': [
      '49X',
      '57X',
      '47X',
      '4900',
      '6900 XD',
    ],
    'يوتونغ (Yutong)': [
      'ZK6122 (حافلة سياحية)',
      'U12',
      'TC12',
      'ZK6129',
      'ZK6858',
      'شاحنة تعدين وتفريغ YTK',
    ],
    'شكمان (Shacman)': [
      'F3000',
      'X3000',
      'M3000',
      'H3000',
    ],
    'سينوتراك / هاوو (Sinotruk / Howo)': [
      'HOWO A7',
      'HOWO T7H',
      'HOWO 371',
      'HOWO TX',
    ],
    'ماك (Mack Trucks)': [
      'Granite',
      'Anthem',
      'Pinnacle',
      'TerraPro',
    ],
  };

  // ========================================================
  // 2. قائمة أنواع المعدات والآلات البناء والطرق (33 نوعاً كاملاً)
  // ========================================================
  static const List<String> equipmentTypes = [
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

  // ========================================================
  // 3. قائمة الشركات المصنعة للمعدات والآلات الثقيلة
  // ========================================================
  static const List<String> equipmentManufacturers = [
    'كاتربيلر (Caterpillar)',
    'بومباغ (Bomag)',
    'هام (Hamm)',
    'ديناباك (Dynapac)',
    'أمان (Ammann)',
    'ساكاي (Sakai)',
    'هيتاشي (Hitachi)',
    'جيل (Gehl)',
    'وكروسون / فاكر نيوسون (Wacker Neuson)',
    'كوماتسو (Komatsu)',
    'جي سي بي (JCB)',
    'بوبكات (Bobcat)',
    'ساني (SANY)',
    'إكس سي إم جي (XCMG)',
    'دوسان / ديفيلون (Doosan / Develon)',
    'هيونداي للصناعات الثقيلة (Hyundai Construction)',
    'ليبهر (Liebherr)',
    'تادانو (Tadano)',
    'فولفو للمعدات (Volvo CE)',
    'كوبيلكو (Kobelco)',
    'جينيك / تيركس (Genie / Terex)',
    'أطلس كوبكو (Atlas Copco)',
    'بوتزمايستر (Putzmeister)',
    'شورينج (Schwing Stetter)',
    'فيرمير (Vermeer)',
    'ديتش ويتش (Ditch Witch)',
    'كايسر كومبريسورز (Kaeser)',
    'هوسكفارنا للإنشاءات (Husqvarna)',
    'لينكولن إلكتريك (Lincoln Electric)',
    'ميلر ويلدرز (Miller)',
  ];

  // ========================================================
  // 4. خريطة ربط نوع المعدة بالشركات المصنعة المتخصصة
  // ========================================================
  static const Map<String, List<String>> equipmentTypeToManufacturersMap = {
    'اسطوانات الدمك': [
      'أمان (Ammann)',
      'بومباغ (Bomag)',
      'جيل (Gehl)',
      'ديناباك (Dynapac)',
      'ساكاي (Sakai)',
      'كاتربيلر (Caterpillar)',
      'هام (Hamm)',
      'هيتاشي (Hitachi)',
      'وكروسون / فاكر نيوسون (Wacker Neuson)',
      'كوماتسو (Komatsu)',
      'جي سي بي (JCB)',
      'ساني (SANY)',
      'إكس سي إم جي (XCMG)',
      'فولفو للمعدات (Volvo CE)',
    ],
    'الحفارات': [
      'كاتربيلر (Caterpillar)',
      'كوماتسو (Komatsu)',
      'هيتاشي (Hitachi)',
      'جي سي بي (JCB)',
      'دوسان / ديفيلون (Doosan / Develon)',
      'ساني (SANY)',
      'هيونداي للصناعات الثقيلة (Hyundai Construction)',
      'فولفو للمعدات (Volvo CE)',
      'كوبيلكو (Kobelco)',
      'ليبهر (Liebherr)',
      'بوبكات (Bobcat)',
      'إكس سي إم جي (XCMG)',
    ],
    'ممهدات الطرق': [
      'كاتربيلر (Caterpillar)',
      'كوماتسو (Komatsu)',
      'ساني (SANY)',
      'إكس سي إم جي (XCMG)',
      'فولفو للمعدات (Volvo CE)',
    ],
    'آلات تسوية الأراضي': [
      'كاتربيلر (Caterpillar)',
      'كوماتسو (Komatsu)',
      'إكس سي إم جي (XCMG)',
      'ساني (SANY)',
    ],
    'شفرات الجرافات': [
      'كاتربيلر (Caterpillar)',
      'كوماتسو (Komatsu)',
      'بوبكات (Bobcat)',
    ],
    'الرافعة المقصية': [
      'جينيك / تيركس (Genie / Terex)',
      'جي سي بي (JCB)',
      'إكس سي إم جي (XCMG)',
      'ساني (SANY)',
    ],
    'رافعة برجية': [
      'ليبهر (Liebherr)',
      'تادانو (Tadano)',
      'ساني (SANY)',
      'إكس سي إم جي (XCMG)',
      'جينيك / تيركس (Genie / Terex)',
      'كوبيلكو (Kobelco)',
    ],
    'رافعة شوكية': [
      'جي سي بي (JCB)',
      'جيل (Gehl)',
      'بوبكات (Bobcat)',
      'كاتربيلر (Caterpillar)',
      'كوماتسو (Komatsu)',
      'هيونداي للصناعات الثقيلة (Hyundai Construction)',
    ],
    'عربات نقل المواد': [
      'بوبكات (Bobcat)',
      'جيل (Gehl)',
      'دوسان / ديفيلون (Doosan / Develon)',
      'هيونداي للصناعات الثقيلة (Hyundai Construction)',
      'كوماتسو (Komatsu)',
    ],
    'طلمبات خرسانة': [
      'بوتزمايستر (Putzmeister)',
      'شورينج (Schwing Stetter)',
      'ساني (SANY)',
      'إكس سي إم جي (XCMG)',
    ],
    'شاحنات خلط الخرسانة': [
      'شورينج (Schwing Stetter)',
      'ليبهر (Liebherr)',
      'ساني (SANY)',
      'مرسيدس-بنز (شاحنات)',
      'مان (MAN)',
    ],
    'شاحنات القلاب': [
      'كاتربيلر (Caterpillar)',
      'كوماتسو (Komatsu)',
      'هيتاشي (Hitachi)',
      'فولفو للمعدات (Volvo CE)',
      'مرسيدس-بنز (شاحنات)',
      'سكانيا (Scania)',
      'مان (MAN)',
    ],
    'شاحنات النقل الثقيل': [
      'فولفو للمعدات (Volvo CE)',
      'كاتربيلر (Caterpillar)',
      'كوماتسو (Komatsu)',
      'مرسيدس-بنز (شاحنات)',
      'مان (MAN)',
      'سكانيا (Scania)',
    ],
    'فرادة الأسفلت': [
      'بومباغ (Bomag)',
      'ديناباك (Dynapac)',
      'كاتربيلر (Caterpillar)',
      'أمان (Ammann)',
      'فولفو للمعدات (Volvo CE)',
      'ساني (SANY)',
    ],
    'مقاشط الطرق': [
      'بومباغ (Bomag)',
      'ديناباك (Dynapac)',
      'كاتربيلر (Caterpillar)',
      'ساني (SANY)',
    ],
    'طرقات الأسفلت': [
      'بومباغ (Bomag)',
      'هام (Hamm)',
      'أمان (Ammann)',
      'ساكاي (Sakai)',
      'وكروسون / فاكر نيوسون (Wacker Neuson)',
      'أطلس كوبكو (Atlas Copco)',
    ],
    'ضواغط الهواء': [
      'أطلس كوبكو (Atlas Copco)',
      'كايسر كومبريسورز (Kaeser)',
      'وكروسون / فاكر نيوسون (Wacker Neuson)',
    ],
    'قاطعات الأسفلت': [
      'هوسكفارنا للإنشاءات (Husqvarna)',
      'وكروسون / فاكر نيوسون (Wacker Neuson)',
    ],
    'نشارات الأسفلت': [
      'هوسكفارنا للإنشاءات (Husqvarna)',
      'وكروسون / فاكر نيوسون (Wacker Neuson)',
    ],
    'فراكات الخرسانة': [
      'وكروسون / فاكر نيوسون (Wacker Neuson)',
      'هوسكفارنا للإنشاءات (Husqvarna)',
    ],
    'هزازات الخرسانة': [
      'وكروسون / فاكر نيوسون (Wacker Neuson)',
      'هوسكفارنا للإنشاءات (Husqvarna)',
    ],
    'مضخات المياه للموقع': [
      'وكروسون / فاكر نيوسون (Wacker Neuson)',
      'أطلس كوبكو (Atlas Copco)',
    ],
    'شاهدات الحفر الأفقي': [
      'فيرمير (Vermeer)',
      'ديتش ويتش (Ditch Witch)',
    ],
    'فطاحل الحفر': [
      'فيرمير (Vermeer)',
      'ديتش ويتش (Ditch Witch)',
      'ساني (SANY)',
      'كاتربيلر (Caterpillar)',
    ],
    'معدات رش الخرسانة': [
      'بوتزمايستر (Putzmeister)',
      'شورينج (Schwing Stetter)',
    ],
    'وعدات اللحام الميداني': [
      'لينكولن إلكتريك (Lincoln Electric)',
      'ميلر ويلدرز (Miller)',
      'وكروسون / فاكر نيوسون (Wacker Neuson)',
    ],
    'موتوسير': [
      'هوسكفارنا للإنشاءات (Husqvarna)',
      'وكروسون / فاكر نيوسون (Wacker Neuson)',
    ],
    'ميكسات الخرسانة': [
      'شورينج (Schwing Stetter)',
      'ساني (SANY)',
      'وكروسون / فاكر نيوسون (Wacker Neuson)',
    ],
    'رشاشات الأسفلت': [
      'بومباغ (Bomag)',
      'ديناباك (Dynapac)',
      'أمان (Ammann)',
    ],
    'سخانات الأسفلت': [
      'بومباغ (Bomag)',
      'ديناباك (Dynapac)',
      'أمان (Ammann)',
    ],
    'شاحنات هدم المباني': [
      'كاتربيلر (Caterpillar)',
      'كوماتسو (Komatsu)',
      'فولفو للمعدات (Volvo CE)',
      'هيتاشي (Hitachi)',
    ],
    'معدات حفر الأنفاق': [
      'كاتربيلر (Caterpillar)',
      'كوماتسو (Komatsu)',
      'ساني (SANY)',
    ],
    'غلايات القطران': [
      'بومباغ (Bomag)',
      'ديناباك (Dynapac)',
    ],
  };

  // ========================================================
  // 5. دوال مساعدة سهلة الاستخدام ومقاومة للأخطاء
  // ========================================================

  /// استرجاع موديلات الشاحنات لشركة معينة
  static List<String> getTruckModelsForBrand(String? brandName) {
    if (brandName == null || brandName.trim().isEmpty) return [];
    final trimmed = brandName.trim();

    for (final entry in truckBrandModelsMap.entries) {
      if (entry.key == trimmed || entry.key.contains(trimmed) || trimmed.contains(entry.key)) {
        return entry.value;
      }
    }
    return ['موديل عام / شاحنة نقل', 'مخصص'];
  }

  /// استرجاع الشركات المصنعة لنوع معدة معين
  static List<String> getManufacturersForEquipmentType(String? equipmentType) {
    if (equipmentType == null || equipmentType.trim().isEmpty) {
      return equipmentManufacturers;
    }
    final trimmed = equipmentType.trim();

    for (final entry in equipmentTypeToManufacturersMap.entries) {
      if (entry.key == trimmed || entry.key.contains(trimmed) || trimmed.contains(entry.key)) {
        return entry.value;
      }
    }
    return equipmentManufacturers;
  }

  /// استرجاع الموديلات المقترحة لمعدة معينة ولشركة مصنعة معينة
  static List<String> getModelsForEquipmentAndManufacturer(String? equipmentType, String? manufacturer) {
    if (manufacturer == null || manufacturer.trim().isEmpty) return [];
    final mfg = manufacturer.trim();
    final eq = equipmentType?.trim() ?? '';

    // أمثلة مخصصة شائعة جداً
    if (eq.contains('اسطوانات الدمك') || eq.contains('دمك')) {
      if (mfg.contains('بومباغ') || mfg.toLowerCase().contains('bomag')) {
        return ['BW 211 D-5', 'BW 120 AD-5', 'BW 161 AD-4', 'BW 213 D-5', 'BW 219 D-5', 'BW 24 RH (مطاطية)'];
      }
      if (mfg.contains('هام') || mfg.toLowerCase().contains('hamm')) {
        return ['3411', 'HD 12 VV', 'HD+ 90i', 'GRW 280 (مطاطية)', 'HD 14 VV', '3520'];
      }
      if (mfg.contains('ديناباك') || mfg.toLowerCase().contains('dynapac')) {
        return ['CA250D', 'CC1200', 'CA300D', 'CA3500D', 'CC4200'];
      }
      if (mfg.contains('كاتربيلر') || mfg.toLowerCase().contains('caterpillar') || mfg.toLowerCase().contains('cat')) {
        return ['CS56B', 'CB24B', 'CS74B', 'CP56B', 'CB10', 'CS11 GC'];
      }
      if (mfg.contains('أمان') || mfg.toLowerCase().contains('ammann')) {
        return ['ARX 26', 'ASC 110', 'ARS 130', 'ARX 45', 'AV 95'];
      }
      if (mfg.contains('ساكاي') || mfg.toLowerCase().contains('sakai')) {
        return ['SV525D', 'TW504', 'SW850', 'GW750 (مطاطية)', 'SV512'];
      }
      if (mfg.contains('هيتاشي') || mfg.toLowerCase().contains('hitachi')) {
        return ['ZC125M', 'ZC50C', 'ZC35C'];
      }
      if (mfg.contains('وكروسون') || mfg.toLowerCase().contains('wacker')) {
        return ['RD 18', 'RD 27', 'RD 45', 'RC 70', 'RT 82'];
      }
    }

    if (eq.contains('حفار') || eq.contains('الحفارات')) {
      if (mfg.contains('كاتربيلر') || mfg.toLowerCase().contains('cat')) {
        return ['CAT 320', 'CAT 325D', 'CAT 330', 'CAT 336', 'CAT 349', 'CAT 312'];
      }
      if (mfg.contains('كوماتسو') || mfg.toLowerCase().contains('komatsu')) {
        return ['PC200-8', 'PC220', 'PC300', 'PC400', 'PC800', 'PC130'];
      }
      if (mfg.contains('هيتاشي') || mfg.toLowerCase().contains('hitachi')) {
        return ['ZX200-5G', 'ZX240', 'ZX330', 'ZX470', 'ZX870'];
      }
      if (mfg.contains('ساني') || mfg.toLowerCase().contains('sany')) {
        return ['SY215C', 'SY365H', 'SY500H', 'SY75C', 'SY135C'];
      }
      if (mfg.contains('دوسان') || mfg.toLowerCase().contains('doosan')) {
        return ['DX225LCA', 'DX300LCA', 'DX340LCA', 'DX520LCA'];
      }
      if (mfg.contains('هيونداي') || mfg.toLowerCase().contains('hyundai')) {
        return ['R210-7', 'R220LC-9', 'R300LC-9', 'HX220L', 'HX380L'];
      }
    }

    if (eq.contains('رافعة برجية') || eq.contains('ونش')) {
      if (mfg.contains('ليبهر') || mfg.toLowerCase().contains('liebherr')) {
        return ['LTM 1100-4.2', 'LTM 1250-5.1', 'LTM 1500', '150 EC-B', '280 EC-H'];
      }
      if (mfg.contains('تادانو') || mfg.toLowerCase().contains('tadano')) {
        return ['GR-500EX', 'GR-700EX', 'GR-1000EX', 'ATF 100G'];
      }
      if (mfg.contains('إكس سي إم جي') || mfg.toLowerCase().contains('xcmg')) {
        return ['QY50K', 'QY70K', 'XCT100', 'XCA220'];
      }
      if (mfg.contains('ساني') || mfg.toLowerCase().contains('sany')) {
        return ['STC500', 'STC750', 'SAC2500'];
      }
    }

    if (eq.contains('طلمبات خرسانة')) {
      if (mfg.contains('بوتزمايستر') || mfg.toLowerCase().contains('putzmeister')) {
        return ['BSF 36-4', 'BSF 42-5', 'BSF 56-5', 'BSA 1409 D (أرضية)'];
      }
      if (mfg.contains('شورينج') || mfg.toLowerCase().contains('schwing')) {
        return ['S 36 X', 'S 43 SX', 'S 58 SX', 'SP 2800'];
      }
      if (mfg.contains('ساني') || mfg.toLowerCase().contains('sany')) {
        return ['Sany 49m Boom', 'Sany 56m Boom', 'Sany 66m Boom', 'HBT80 Trailer'];
      }
    }

    return ['طراز موحد', 'مواصفات قياسية', 'مخصص'];
  }
}

