import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/car_data_constants.dart';
import '../../../core/constants/machinery_trucks_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/brand_logo_widget.dart';
import '../../../core/widgets/success_feedback_dialog.dart';
import '../../../core/widgets/vehicle_images_picker_widget.dart';

class AddAdScreen extends StatefulWidget {
  final bool isAuction;
  const AddAdScreen({super.key, this.isAuction = false});

  @override
  State<AddAdScreen> createState() => _AddAdScreenState();
}

class _AddAdScreenState extends State<AddAdScreen> {
  // Mode Switcher: 0 = Sale Ad, 1 = Wanted Car Request
  int _adMode = 0;

  // Car Request State
  String? _reqBrand;
  final TextEditingController _reqModelController = TextEditingController();
  String? _reqYearMin = '2020';
  String? _reqYearMax = '2024';
  final TextEditingController _reqBudgetController = TextEditingController();
  String? _reqCity = 'طرابلس';
  String? _reqTransmission = 'أوتوماتيك';
  String? _reqFuel = 'بنزين';
  final TextEditingController _reqNotesController = TextEditingController();
  bool _isPublishingRequest = false;

  // Wizard State
  int _currentStep = 0;
  final int _totalSteps = 6;

  // New Fields State
  String? _selectedMainCategory;
  final TextEditingController _adTitleController = TextEditingController();
  String? _selectedCountry;
  final TextEditingController _neighborhoodController = TextEditingController();
  String? _selectedRegionalSpec;
  
  final TextEditingController _advertiserNameController = TextEditingController();
  final TextEditingController _advertiserPhoneController = TextEditingController();
  bool _allowSimilarAds = true;

  // Selectors State
  String? _selectedBrand;
  String? _selectedModel;
  String? _selectedYear;
  String? _selectedCondition;
  
  String? _selectedTransmission;
  String? _selectedFuel;
  String? _selectedBody;

  String? _selectedPriceOption;
  String? _selectedCity;

  // Auction & Sale State
  late bool _isAuction;
  final TextEditingController _salePriceController = TextEditingController();
  final TextEditingController _mileageController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _startPriceController = TextEditingController();
  final TextEditingController _stepValueController = TextEditingController();
  final TextEditingController _depositController = TextEditingController();
  List<String> _uploadedImages = [];

  // Features State
  String _activeFeaturesTab = 'التقنية';
  final List<String> _selectedTechFeatures = [];
  final List<String> _selectedExtFeatures = [];
  final List<String> _selectedIntFeatures = [];

  final List<String> _allTechFeatures = ['تنبيه الاصطدام الامامي', 'قفل الباب تلقائي', 'تنبيه النقاط العمياء', 'كاميرا 360°', 'تنبيه مغادرة المسار', 'كاميرا خلفية', 'حساس ضغط الاطارات', 'مانع انزلاق', 'رادار', 'مثبت سرعة', 'مساعد الاصطفاف', 'فرامل ABS'];
  final List<String> _allExtFeatures = ['مصابيح ليد', 'جنوط', 'حساسات أمامية', 'حساسات خلفية', 'مرايا كهربائية', 'مرايا قابلة للطي كهربائيا', 'دخول بدون مفتاح', 'أنوار نهارية', 'مصابيح زينون', 'إطار احتياطي'];
  final List<String> _allIntFeatures = ['شاشة لمس', 'بلوتوث', 'شاشة وسائط', 'أوامر صوتية', 'نظام ملاحة / خرائط', 'مكيف هواء', 'تحكم مقود', 'مقاعد جلد'];

  bool _isPublishing = false;

  List<dynamic> _brandsData = CarDataConstants.getInitialBrandsData();
  List<String> _brands = CarDataConstants.brands;
  List<String> _models = [];
  List<String> _cities = [];
  final List<String> _countries = ['ليبيا'];
  final List<String> _years = List.generate(37, (index) => (2026 - index).toString());
  final List<String> _regionalSpecs = ['مواصفات كورية', 'مواصفات خليجية', 'مواصفات أمريكية', 'مواصفات أوروبية', 'مواصفات صينية'];
  
  // خاص بالشاحنات والمعدات
  String? _selectedTruckType;
  String? _selectedEquipmentType;
  List<String> _equipmentTypes = MachineryTrucksConstants.equipmentTypes;
  
  bool _isLoadingData = true;

  @override
  void initState() {
    super.initState();
    _isAuction = widget.isAuction;
    _fetchMetaData();
  }

  @override
  void dispose() {
    _adTitleController.dispose();
    _neighborhoodController.dispose();
    _advertiserNameController.dispose();
    _advertiserPhoneController.dispose();
    _reqModelController.dispose();
    _reqBudgetController.dispose();
    _reqNotesController.dispose();
    _salePriceController.dispose();
    _mileageController.dispose();
    _descriptionController.dispose();
    _startPriceController.dispose();
    _stepValueController.dispose();
    _depositController.dispose();
    super.dispose();
  }

  Future<void> _fetchMetaData() async {
    try {
      final brandsRes = await ApiClient.get('/metadata/brands');
      final citiesRes = await ApiClient.get('/metadata/cities');
      
      if (mounted) {
        setState(() {
          _brandsData = brandsRes.data;
          _syncBrandsForCurrentCategory();
          _cities = (citiesRes.data as List).map((c) => c['name'].toString()).toList();
          _isLoadingData = false;
          if (_selectedBrand != null && _selectedBrand!.isNotEmpty) {
            _updateModelsForBrand(_selectedBrand);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingData = false;
          _brandsData = CarDataConstants.getInitialBrandsData();
          _syncBrandsForCurrentCategory();
          _cities = ['طرابلس', 'بنغازي', 'مصراتة', 'الزاوية', 'البيضاء', 'سبها', 'الخمس', 'سرت', 'طبرق'];
          if (_selectedBrand != null && _selectedBrand!.isNotEmpty) {
            _updateModelsForBrand(_selectedBrand);
          }
        });
      }
    }
  }

  void _syncBrandsForCurrentCategory() {
    if (_selectedMainCategory == 'trucks') {
      _brands = MachineryTrucksConstants.truckBrands;
    } else if (_selectedMainCategory == 'heavy_equipment') {
      _brands = MachineryTrucksConstants.getManufacturersForEquipmentType(_selectedEquipmentType);
    } else {
      _brands = CarDataConstants.brands;
    }
  }

  void _onMainCategorySelected(String category) {
    setState(() {
      _selectedMainCategory = category;
      _selectedBrand = null;
      _selectedModel = null;
      _selectedTruckType = null;
      _selectedEquipmentType = null;
      _models = [];
      _syncBrandsForCurrentCategory();
    });
  }

  void _onEquipmentTypeChanged(String? eqType) {
    setState(() {
      _selectedEquipmentType = eqType;
      _selectedBrand = null;
      _selectedModel = null;
      _brands = MachineryTrucksConstants.getManufacturersForEquipmentType(eqType);
      _models = [];
    });
  }

  void _updateModelsForBrand(String? brandName) {
    if (brandName == null || brandName.trim().isEmpty) {
      _models = [];
      return;
    }
    if (_selectedMainCategory == 'trucks') {
      _models = MachineryTrucksConstants.getTruckModelsForBrand(brandName);
    } else if (_selectedMainCategory == 'heavy_equipment') {
      _models = MachineryTrucksConstants.getModelsForEquipmentAndManufacturer(_selectedEquipmentType, brandName);
    } else {
      _models = _extractModelsForBrand(brandName);
    }
  }

  List<String> _extractModelsForBrand(String? brandName) {
    if (brandName == null || brandName.trim().isEmpty) {
      return [];
    }
    final target = brandName.trim();
    final List<String> found = [];

    if (_brandsData.isNotEmpty) {
      for (final item in _brandsData) {
        if (item is Map) {
          final name = item['name']?.toString().trim();
          final slug = item['slug']?.toString().trim();
          if (name == target || (slug != null && slug.toLowerCase() == target.toLowerCase())) {
            final rawModels = item['models'];
            if (rawModels is List && rawModels.isNotEmpty) {
              for (final m in rawModels) {
                if (m is Map) {
                  final mName = m['name']?.toString().trim();
                  if (mName != null && mName.isNotEmpty) {
                    found.add(mName);
                  }
                } else if (m is String && m.trim().isNotEmpty) {
                  found.add(m.trim());
                }
              }
            }
            break;
          }
        }
      }
    }

    if (found.isEmpty) {
      found.addAll(CarDataConstants.getModelsForBrand(target));
    }

    return found;
  }

  void _onBrandChanged(String? brandName) {
    setState(() {
      _selectedBrand = brandName;
      _selectedModel = null;
      _updateModelsForBrand(brandName);
    });
  }

  Future<void> _publishCarRequest() async {
    final make = _reqBrand ?? _selectedBrand ?? '';
    final model = _reqModelController.text.trim();
    final budget = double.tryParse(_reqBudgetController.text.trim());

    if (make.isEmpty || model.isEmpty || budget == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى تحديد الماركة والموديل والميزانية المطلوبة'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isPublishingRequest = true);

    try {
      await ApiClient.post('/car-requests', data: {
        'make': make,
        'model': model,
        'year_min': int.tryParse(_reqYearMin ?? '2020') ?? 2020,
        'year_max': int.tryParse(_reqYearMax ?? '2024') ?? 2024,
        'budget': budget,
        'city': _reqCity ?? 'طرابلس',
        'transmission': _reqTransmission ?? 'أوتوماتيك',
        'fuel_type': _reqFuel ?? 'بنزين',
        'notes': _reqNotesController.text.trim(),
      });

      if (mounted) {
        setState(() => _isPublishingRequest = false);
        SuccessFeedbackDialog.show(
          context: context,
          title: 'تم نشر طلب السيارة بنجاح',
          message: 'تم إدراج طلبك في قسم السيارات المطلوبة وسيقوم أصحاب المعارض والبائعين بتقديم أفضل العروض مباشرة إليك.',
          onConfirm: () => Navigator.of(context).pop(),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPublishingRequest = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppHelpers.extractErrorMessage(e, 'يجب تسجيل الدخول أولاً لنشر طلب سيارة')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _publishAd() async {
    setState(() {
      _isPublishing = true;
    });

    try {
      final defaultTitle = _selectedMainCategory == 'heavy_equipment'
          ? '${_selectedEquipmentType ?? "معدة"} ${_selectedBrand ?? ""} ${_selectedModel ?? ""}'.trim()
          : (_selectedMainCategory == 'trucks'
              ? '${_selectedTruckType ?? "شاحنة"} ${_selectedBrand ?? ""} ${_selectedModel ?? ""}'.trim()
              : '${_selectedBrand ?? "سيارة"} ${_selectedModel ?? ""} ${_selectedYear ?? "2024"}'.trim());

      final enteredPrice = _isAuction
          ? (double.tryParse(_startPriceController.text.trim()) ?? 0)
          : (double.tryParse(_salePriceController.text.trim()) ?? 0);

      final payload = <String, dynamic>{
        'main_category': _selectedMainCategory,
        'sub_category': _selectedMainCategory == 'heavy_equipment'
            ? (_selectedEquipmentType ?? 'معدات وآلات ثقيلة')
            : (_selectedMainCategory == 'trucks'
                ? (_selectedTruckType ?? 'شاحنات ونقل')
                : (_selectedBody ?? 'سيارات خاصة')),
        'ad_title': _adTitleController.text.trim().isNotEmpty
            ? _adTitleController.text.trim()
            : defaultTitle,
        'make': _selectedBrand ?? (_selectedMainCategory == 'heavy_equipment' ? 'كاتربيلر' : (_selectedMainCategory == 'trucks' ? 'مرسيدس-بنز' : 'تويوتا')),
        'model': _selectedModel ?? 'موديل عام',
        'year': int.tryParse(_selectedYear ?? '2024') ?? 2024,
        'price': enteredPrice,
        'mileage': double.tryParse(_mileageController.text.trim()) ?? 0,
        'country': _selectedCountry ?? 'ليبيا',
        'city': _selectedCity ?? 'طرابلس',
        'neighborhood': _neighborhoodController.text.trim().isNotEmpty ? _neighborhoodController.text.trim() : (_selectedCity ?? 'طرابلس'),
        'condition': _selectedCondition ?? 'مستعمل',
        'body_type': _selectedMainCategory == 'trucks'
            ? (_selectedTruckType ?? 'شاحنة')
            : (_selectedMainCategory == 'heavy_equipment' ? (_selectedEquipmentType ?? 'معدة ثقيلة') : (_selectedBody ?? 'سيدان')),
        'transmission': _selectedTransmission ?? 'اوتوماتيك',
        'fuel_type': _selectedFuel ?? (_selectedMainCategory == 'private_cars' ? 'بنزين' : 'ديزل'),
        'regional_specs': _selectedRegionalSpec,
        'internal_features': _selectedIntFeatures,
        'external_features': _selectedExtFeatures,
        'technical_features': _selectedTechFeatures,
        'allow_similar_ads': _allowSimilarAds,
        'advertiser_info': {
          'name': _advertiserNameController.text.trim(),
          'phone': _advertiserPhoneController.text.trim(),
          'price_option': _selectedPriceOption,
        },
        'is_auction': _isAuction,
        'is_for_rent': false,
        'description': _descriptionController.text.trim().isNotEmpty
            ? _descriptionController.text.trim()
            : defaultTitle,
        'images': _uploadedImages,
      };

      if (_isAuction) {
        payload['start_price'] = enteredPrice > 0 ? enteredPrice : 10000;
        payload['step_value'] = double.tryParse(_stepValueController.text.trim()) ?? 2500;
        payload['deposit_amount'] = double.tryParse(_depositController.text.trim()) ?? 5000;
        payload['starts_at'] = DateTime.now().toIso8601String();
        payload['ends_at'] = DateTime.now().add(const Duration(days: 1)).toIso8601String();
        payload['advertiser_name'] = _advertiserNameController.text.trim();
        payload['advertiser_phone'] = _advertiserPhoneController.text.trim();
        await ApiClient.post('/auctions', data: payload);
      } else {
        await ApiClient.post('/vehicles', data: payload);
      }

      if (mounted) {
        setState(() => _isPublishing = false);
        SuccessFeedbackDialog.show(
          context: context,
          title: 'تم استلام إعلانك بنجاح',
          message: 'إعلانك الآن قيد مراجعة الإدارة وسيُعرض تلقائياً فور اعتماده.',
          onConfirm: () => Navigator.of(context).pop(),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPublishing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppHelpers.extractErrorMessage(e, 'تعذر نشر الإعلان، تأكد من تسجيل الدخول وصحة البيانات')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      setState(() {
        _currentStep++;
      });
    } else {
      _publishAd();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    }
  }

  // --- UI Builders ---

  Widget _buildStepIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        children: List.generate(_totalSteps, (index) {
          final isCompleted = index < _currentStep;
          final isActive = index == _currentStep;
          
          return Expanded(
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive || isCompleted ? AppColors.accent : const Color(0xFF2C313C),
                  ),
                  child: Center(
                    child: isCompleted
                        ? const Icon(Icons.check, color: Colors.white, size: 14)
                        : Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: isActive || isCompleted ? Colors.white : Colors.white54,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                  ),
                ),
                if (index < _totalSteps - 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      color: isCompleted ? AppColors.accent : const Color(0xFF2C313C),
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildMainCategoryStep();
      case 1:
        return _buildBasicInfoStep();
      case 2:
        return _buildSpecsStep();
      case 3:
        return _buildFeaturesStep();
      case 4:
        return _buildPriceStep();
      case 5:
        return _buildImagesAndAdvertiserStep();
      default:
        return const SizedBox();
    }
  }

  Widget _buildMainCategoryStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepTitle('القسم الرئيسي', Icons.category),
        const SizedBox(height: 24),
        const Text(
          'ما الذي تود بيعه او الاعلان عنه ؟',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        _buildCategoryCard('السيارات الخاصة', Icons.directions_car, 'private_cars'),
        const SizedBox(height: 16),
        _buildCategoryCard('الشاحنات', Icons.local_shipping, 'trucks'),
        const SizedBox(height: 16),
        _buildCategoryCard('المعدات الثقيلة والالات', Icons.precision_manufacturing, 'heavy_equipment'),
      ],
    );
  }

  Widget _buildCategoryCard(String title, IconData icon, String value) {
    final isSelected = _selectedMainCategory == value;
    return GestureDetector(
      onTap: () => _onMainCategorySelected(value),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent.withOpacity(0.2) : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.accent : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppColors.accent : Colors.white70, size: 32),
            const SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? AppColors.accent : Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            if (isSelected) const Icon(Icons.check_circle, color: AppColors.accent),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicInfoStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepTitle('المعلومات الأساسية', Icons.info_outline),
        const SizedBox(height: 16),
        
        // Ad Title
        const Text('عنوان الإعلان', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _buildTextField(_adTitleController, 'مثلاً: للبيع سيارة كيا كادينزا 2012'),
        const SizedBox(height: 16),

        // Location
        const Text('الموقع', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _buildDropdown('البلد', _countries, _selectedCountry, (val) => setState(() => _selectedCountry = val)),
        const SizedBox(height: 12),
        _buildDropdown('المدينة', _cities, _selectedCity, (val) => setState(() => _selectedCity = val)),
        const SizedBox(height: 12),
        _buildTextField(_neighborhoodController, 'المنطقة أو الحي'),
        const SizedBox(height: 24),

        if (_isLoadingData)
          const Center(child: CircularProgressIndicator(color: AppColors.accent))
        else ...[
          Text(
            _selectedMainCategory == 'trucks'
                ? 'تفاصيل الشاحنة'
                : (_selectedMainCategory == 'heavy_equipment'
                    ? 'تفاصيل المعدة أو الآلة الإنشائية'
                    : 'تفاصيل المركبة'),
            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          if (_selectedMainCategory == 'trucks') ...[
            _buildDropdown(
              'نوع الشاحنة / الاستخدام',
              MachineryTrucksConstants.truckSubCategories,
              _selectedTruckType,
              (val) => setState(() => _selectedTruckType = val),
            ),
            const SizedBox(height: 12),
          ],

          if (_selectedMainCategory == 'heavy_equipment') ...[
            _buildDropdown(
              'نوع المعدة أو الآلة (33 نوعاً)',
              _equipmentTypes,
              _selectedEquipmentType,
              _onEquipmentTypeChanged,
            ),
            const SizedBox(height: 12),
          ],

          _buildBrandDropdown(),
          const SizedBox(height: 12),

          _buildDropdown(
            _selectedBrand == null
                ? (_selectedMainCategory == 'heavy_equipment'
                    ? 'اختر الشركة المصنعة أولاً'
                    : 'اختر الماركة أولاً')
                : (_models.isEmpty ? 'لا توجد موديلات متاحة' : 'اختر الموديل / الطراز'),
            _models,
            _selectedModel,
            (val) => setState(() => _selectedModel = val),
          ),
          const SizedBox(height: 12),

          _buildDropdown(
            _selectedMainCategory == 'heavy_equipment' ? 'سنة الصنع / التوريد' : 'سنة الصنع',
            _years,
            _selectedYear,
            (val) => setState(() => _selectedYear = val),
          ),
          const SizedBox(height: 16),
          
          if (_selectedMainCategory != 'heavy_equipment') ...[
            const Text('المواصفات الإقليمية', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildChoiceChips(_regionalSpecs, _selectedRegionalSpec, (val) => setState(() => _selectedRegionalSpec = val)),
            const SizedBox(height: 16),
          ],

          const Text('الحالة', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildChoiceChips(['مستعمل', 'جديد', 'به أضرار'], _selectedCondition, (val) => setState(() => _selectedCondition = val)),
        ],
      ],
    );
  }

  Widget _buildSpecsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepTitle('المواصفات الفنية', Icons.settings),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(8)),
          child: TextField(
            controller: _mileageController,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: const InputDecoration(
              hintText: 'المسافة المقطوعة',
              hintStyle: TextStyle(color: Colors.white54, fontSize: 14),
              suffixText: 'كم',
              suffixStyle: TextStyle(color: Colors.white54, fontSize: 14),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('ناقل الحركة', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _buildChoiceChips(['أوتوماتيك', 'عادي'], _selectedTransmission, (val) => setState(() => _selectedTransmission = val)),
        const SizedBox(height: 16),
        const Text('نوع الوقود', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _buildChoiceChips(['بنزين', 'ديزل', 'هجين', 'كهرباء'], _selectedFuel, (val) => setState(() => _selectedFuel = val)),
        const SizedBox(height: 16),
        const Text('نوع الهيكل', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _buildChoiceChips(['صالون', 'SUV', 'نقل/بضائع', 'أخرى'], _selectedBody, (val) => setState(() => _selectedBody = val)),
      ],
    );
  }

  Widget _buildFeaturesStep() {
    final currentList = _activeFeaturesTab == 'التقنية'
        ? _allTechFeatures
        : (_activeFeaturesTab == 'الخارجية' ? _allExtFeatures : _allIntFeatures);

    final selectedList = _activeFeaturesTab == 'التقنية'
        ? _selectedTechFeatures
        : (_activeFeaturesTab == 'الخارجية' ? _selectedExtFeatures : _selectedIntFeatures);

    final isAllSelected = selectedList.length == currentList.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildStepTitle('المميزات والتجهيزات', Icons.star),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  if (isAllSelected) {
                    selectedList.clear();
                  } else {
                    selectedList.clear();
                    selectedList.addAll(currentList);
                  }
                });
              },
              icon: Icon(
                isAllSelected ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                color: AppColors.accent,
                size: 18,
              ),
              label: Text(
                isAllSelected ? 'إلغاء تحديد الكل' : 'اختيار الكل (${_activeFeaturesTab})',
                style: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Quick Global Action Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'تحديد سريع للمواصفات الكاملة (فل أوبشن):',
                style: TextStyle(color: Colors.white70, fontSize: 11.5),
              ),
              InkWell(
                onTap: () {
                  setState(() {
                    _selectedTechFeatures.clear();
                    _selectedTechFeatures.addAll(_allTechFeatures);
                    _selectedExtFeatures.clear();
                    _selectedExtFeatures.addAll(_allExtFeatures);
                    _selectedIntFeatures.clear();
                    _selectedIntFeatures.addAll(_allIntFeatures);
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم اختيار جميع المميزات (تقنية، خارجية، وداخلية) بنجاح'),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.accent, width: 0.8),
                  ),
                  child: const Text(
                    'تحديد الكل (كامل)',
                    style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Row(
          children: [
            _buildFeatureTab('التقنية', _selectedTechFeatures.length),
            _buildFeatureTab('الخارجية', _selectedExtFeatures.length),
            _buildFeatureTab('الداخلية', _selectedIntFeatures.length),
          ],
        ),
        const Divider(height: 1, color: Color(0xFF2C313C)),
        const SizedBox(height: 16),
        if (_activeFeaturesTab == 'التقنية') _buildMultipleChoiceChips(_allTechFeatures, _selectedTechFeatures),
        if (_activeFeaturesTab == 'الخارجية') _buildMultipleChoiceChips(_allExtFeatures, _selectedExtFeatures),
        if (_activeFeaturesTab == 'الداخلية') _buildMultipleChoiceChips(_allIntFeatures, _selectedIntFeatures),
      ],
    );
  }


  Widget _buildFeatureTab(String title, int count) {
    final isActive = _activeFeaturesTab == title;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _activeFeaturesTab = title),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: isActive ? AppColors.accent : Colors.transparent, width: 2)),
          ),
          child: Column(
            children: [
              Text(title, style: TextStyle(color: isActive ? AppColors.accent : Colors.white70, fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 2),
              Text('($count)', style: TextStyle(color: isActive ? AppColors.accent : Colors.white54, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMultipleChoiceChips(List<String> options, List<String> selectedOptions) {
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: options.map((option) {
        final isSelected = selectedOptions.contains(option);
        return InkWell(
          onTap: () {
            setState(() {
              if (isSelected) {
                selectedOptions.remove(option);
              } else {
                selectedOptions.add(option);
              }
            });
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.accent.withOpacity(0.1) : const Color(0xFF1E293B),
              border: Border.all(color: isSelected ? AppColors.accent : Colors.transparent),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelected) ...[
                  const Icon(Icons.check, color: AppColors.accent, size: 16),
                  const SizedBox(width: 6),
                ],
                Text(option, style: TextStyle(color: isSelected ? AppColors.accent : Colors.white70, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPriceStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepTitle('السعر', Icons.monetization_on),
        const SizedBox(height: 16),
        
        SwitchListTile(
          title: const Text('عرض كـ مزاد (Auction)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          subtitle: const Text('تفعيل للمزايدة بدلاً من البيع المباشر', style: TextStyle(color: Colors.white54, fontSize: 12)),
          value: _isAuction,
          onChanged: (val) {
            setState(() {
              _isAuction = val;
            });
          },
          activeColor: AppColors.accent,
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: 16),

        if (_isAuction) ...[
          _buildTextField(_startPriceController, 'السعر الابتدائي للمزاد', suffixText: 'د.ل', isNumber: true),
          const SizedBox(height: 12),
          _buildTextField(_stepValueController, 'قيمة الخطوة الأدنى للمزايدة', suffixText: 'د.ل', isNumber: true),
          const SizedBox(height: 12),
          _buildTextField(_depositController, 'قيمة الضمان (Deposit Amount)', suffixText: 'د.ل', isNumber: true),
          const SizedBox(height: 16),
          const Text('عمولة التطبيق للمشتري: 2% - للبائع: 1%', style: TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold)),
        ] else ...[
          _buildTextField(_salePriceController, 'السعر', suffixText: 'د.ل', isNumber: true),
          const SizedBox(height: 16),
          const Text('خيار السعر', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildChoiceChips(['قابل للتفاوض', 'سعر ثابت', 'للمبادلة'], _selectedPriceOption, (val) => setState(() => _selectedPriceOption = val)),
        ],
      ],
    );
  }

  Widget _buildImagesAndAdvertiserStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepTitle('الصور والوصف', Icons.image),
        const SizedBox(height: 16),
        VehicleImagesPickerWidget(
          images: _uploadedImages,
          folder: 'vehicles',
          onImagesChanged: (urls) => setState(() => _uploadedImages = urls),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(8)),
          child: TextField(
            controller: _descriptionController,
            maxLines: 4,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: const InputDecoration(
              hintText: 'وصف الإعلان (تفاصيل إضافية)...',
              hintStyle: TextStyle(color: Colors.white54, fontSize: 14),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
        ),
        
        const SizedBox(height: 32),
        _buildStepTitle('معلومات المعلن', Icons.person),
        const SizedBox(height: 16),
        _buildTextField(_advertiserNameController, 'الاسم الكامل'),
        const SizedBox(height: 12),
        _buildTextField(_advertiserPhoneController, 'رقم الهاتف', isNumber: true),
        const SizedBox(height: 16),
        
        SwitchListTile(
          title: const Text('إضافة خيار الاعلانات المشابهه', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          subtitle: const Text('يسمح بعرض إعلانات مشابهة لسيارتك للزوار', style: TextStyle(color: Colors.white54, fontSize: 12)),
          value: _allowSimilarAds,
          onChanged: (val) {
            setState(() {
              _allowSimilarAds = val;
            });
          },
          activeColor: AppColors.accent,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController? controller, String hint, {String? suffixText, bool isNumber = false}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white54, fontSize: 14),
          suffixText: suffixText,
          suffixStyle: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildStepTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColors.accent, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ],
    );
  }

  Widget _buildBrandDropdown() {
    IconData brandIcon = Icons.directions_car;
    String brandHint = 'اختر الماركة';
    if (_selectedMainCategory == 'trucks') {
      brandIcon = Icons.local_shipping;
      brandHint = 'اختر شركة الشاحنة';
    } else if (_selectedMainCategory == 'heavy_equipment') {
      brandIcon = Icons.precision_manufacturing;
      brandHint = 'اختر الشركة المصنعة للمعدة';
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _brands.contains(_selectedBrand) ? _selectedBrand : null,
          hint: Row(
            children: [
              Icon(brandIcon, color: AppColors.accent, size: 20),
              const SizedBox(width: 8),
              Text(brandHint, style: const TextStyle(color: Colors.white54, fontSize: 14)),
            ],
          ),
          isExpanded: true,
          dropdownColor: const Color(0xFF1E293B),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54, size: 20),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          items: _brands.map((String brandName) {
            return DropdownMenuItem<String>(
              value: brandName,
              child: Row(
                children: [
                  BrandLogoWidget(brandName: brandName, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      brandName,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: _onBrandChanged,
        ),
      ),
    );
  }

  Widget _buildDropdown(String hint, List<String> items, String? selectedItem, Function(String?) onChanged) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedItem,
          hint: Text(hint, style: const TextStyle(color: Colors.white54, fontSize: 14)),
          isExpanded: true,
          dropdownColor: const Color(0xFF1E293B),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54, size: 20),
          style: const TextStyle(color: Colors.white, fontFamily: 'Cairo', fontSize: 14),
          items: items.map((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(value),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildChoiceChips(List<String> options, String? selectedOption, Function(String) onSelected) {
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: options.map((option) {
        final isSelected = selectedOption == option;
        return InkWell(
          onTap: () => onSelected(option),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.accent : const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelected) ...[
                  const Icon(Icons.check_circle, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                ],
                Text(
                  option,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildModeSegmentedControl() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _adMode = 0),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _adMode == 0 ? AppColors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.directions_car_rounded, size: 16, color: _adMode == 0 ? Colors.white : Colors.white60),
                    const SizedBox(width: 6),
                    Text('إعلان بيع سيارة', style: GoogleFonts.cairo(color: _adMode == 0 ? Colors.white : Colors.white70, fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _adMode = 1),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _adMode == 1 ? AppColors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person_search_rounded, size: 16, color: _adMode == 1 ? Colors.white : Colors.white60),
                    const SizedBox(width: 6),
                    Text('طلب سيارة (مطلوبة)', style: GoogleFonts.cairo(color: _adMode == 1 ? Colors.white : Colors.white70, fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarRequestForm() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.accent.withOpacity(0.3), width: 1),
              ),
              child: Row(
                children: [
                  const Icon(Icons.campaign_outlined, color: AppColors.accent, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'نظام طلبات الشراء المباشرة',
                          style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        Text(
                          'اطلب سيارتك بالمواصفات والميزانية التي تناسبك، وسيصلك إشعارات وعروض فورية من التجار والمعارض.',
                          style: GoogleFonts.cairo(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 1. City FIRST (المدينة بالأعلى)
            Text('المدينة المرغوبة للاستلام / المعاينة *', style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _reqCity,
              dropdownColor: AppColors.surfaceElevated,
              style: GoogleFonts.cairo(color: Colors.white),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.location_on_outlined, color: AppColors.accent),
              ),
              items: (_cities.isNotEmpty ? _cities : ['طرابلس', 'بنغازي', 'مصراتة', 'الزاوية', 'البيضاء', 'طبرق', 'سبها', 'زليتن'])
                  .map((c) => DropdownMenuItem(value: c, child: Text(c, style: GoogleFonts.cairo(color: Colors.white)))).toList(),
              onChanged: (val) => setState(() => _reqCity = val),
            ),
            const SizedBox(height: 14),

            // 2. Make Dropdown
            Text('الماركة المطلوبة *', style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _reqBrand,
              dropdownColor: AppColors.surfaceElevated,
              style: GoogleFonts.cairo(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'اختر الماركة (مثال: تويوتا، مرسيدس...)',
                hintStyle: GoogleFonts.cairo(color: Colors.white38, fontSize: 12.5),
                prefixIcon: const Icon(Icons.directions_car_outlined, color: AppColors.accent),
              ),
              items: (_brands.isNotEmpty ? _brands : ['هيونداي', 'كيا', 'تويوتا', 'مرسيدس بنز', 'بي إم دبليو', 'نيسان', 'ميتسوبيشي', 'شفروليه'])
                  .map((b) => DropdownMenuItem(
                        value: b,
                        child: Row(
                          children: [
                            BrandLogoWidget(brandName: b, size: 24),
                            const SizedBox(width: 10),
                            Text(b, style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                          ],
                        ),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _reqBrand = val),
            ),
            const SizedBox(height: 14),

            // 3. Model
            Text('الموديل المطلوب *', style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _reqModelController,
              style: GoogleFonts.cairo(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'مثال: لاند كروزر VXR، سوناتا، C200...',
                hintStyle: GoogleFonts.cairo(color: Colors.white38, fontSize: 12.5),
                prefixIcon: const Icon(Icons.drive_file_rename_outline, color: Colors.white60),
              ),
            ),
            const SizedBox(height: 14),

            // 4. Year range
            Text('سنة الصنع المرغوبة (من / إلى)', style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _reqYearMin,
                    dropdownColor: AppColors.surfaceElevated,
                    style: GoogleFonts.cairo(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'من سنة'),
                    items: _years.map((y) => DropdownMenuItem(value: y, child: Text(y, style: GoogleFonts.cairo(color: Colors.white)))).toList(),
                    onChanged: (val) => setState(() => _reqYearMin = val),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _reqYearMax,
                    dropdownColor: AppColors.surfaceElevated,
                    style: GoogleFonts.cairo(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'إلى سنة'),
                    items: _years.map((y) => DropdownMenuItem(value: y, child: Text(y, style: GoogleFonts.cairo(color: Colors.white)))).toList(),
                    onChanged: (val) => setState(() => _reqYearMax = val),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 5. Budget
            Text('الميزانية القصوى المتاحة (د.ل) *', style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _reqBudgetController,
              keyboardType: TextInputType.number,
              style: GoogleFonts.cairo(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'مثال: 185000',
                hintStyle: GoogleFonts.cairo(color: Colors.white38, fontSize: 12.5),
                prefixIcon: const Icon(Icons.monetization_on_outlined, color: Colors.greenAccent),
              ),
            ),
            const SizedBox(height: 14),

            // 6. Transmission & Fuel
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ناقل الحركة', style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: _reqTransmission,
                        dropdownColor: AppColors.surfaceElevated,
                        style: GoogleFonts.cairo(color: Colors.white),
                        decoration: const InputDecoration(),
                        items: ['أوتوماتيك', 'يدوي (عادي)', 'أي ناقل']
                            .map((t) => DropdownMenuItem(value: t, child: Text(t, style: GoogleFonts.cairo(color: Colors.white)))).toList(),
                        onChanged: (val) => setState(() => _reqTransmission = val),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('نوع الوقود', style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: _reqFuel,
                        dropdownColor: AppColors.surfaceElevated,
                        style: GoogleFonts.cairo(color: Colors.white),
                        decoration: const InputDecoration(),
                        items: ['بنزين', 'ديزل', 'هجين', 'أي وقود']
                            .map((f) => DropdownMenuItem(value: f, child: Text(f, style: GoogleFonts.cairo(color: Colors.white)))).toList(),
                        onChanged: (val) => setState(() => _reqFuel = val),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),


            // Notes
            Text('مواصفات وشروط إضافية', style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _reqNotesController,
              maxLines: 3,
              style: GoogleFonts.cairo(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'اذكر أي شروط أخرى (مثال: لون أبيض لؤلؤي، ممشى قليل، خالي من الحوادث...)',
                hintStyle: GoogleFonts.cairo(color: Colors.white38, fontSize: 12),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 22),

            // Submit Button
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isPublishingRequest ? null : _publishCarRequest,
                icon: const Icon(Icons.send_rounded, color: Colors.white),
                label: _isPublishingRequest
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(
                        'نشر طلب الشراء لاستقبال العروض',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_box_rounded, color: AppColors.accent, size: 22),
            const SizedBox(width: 8),
            Text(
              _adMode == 0 ? 'إضافة إعلان جديد' : 'طلب سيارة للشراء',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white, size: 20),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildModeSegmentedControl(),
            if (_adMode == 1)
              Expanded(child: _buildCarRequestForm())
            else ...[
              _buildStepIndicator(),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (Widget child, Animation<double> animation) {
                    return SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.05, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: FadeTransition(
                        opacity: animation,
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    key: ValueKey<int>(_currentStep),
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF151923),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SingleChildScrollView(
                      child: _buildStepContent(),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: AppColors.backgroundDark,
                  border: Border(top: BorderSide(color: Color(0xFF1E293B), width: 1)),
                ),
              child: Row(
                children: [
                  if (_currentStep > 0)
                    Expanded(
                      flex: 1,
                      child: OutlinedButton(
                        onPressed: _previousStep,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white24, width: 1),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text('السابق', style: TextStyle(fontSize: 14, color: Colors.white70, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  if (_currentStep > 0) const SizedBox(width: 12),
                  
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: (_currentStep == 0 && _selectedMainCategory == null) || _isPublishing ? null : _nextStep,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 0,
                      ),
                      child: _isPublishing
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _currentStep == _totalSteps - 1 ? 'نشر الإعلان' : 'التالي',
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  _currentStep == _totalSteps - 1 ? Icons.publish : Icons.arrow_back_ios_new,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
}
