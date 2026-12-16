import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import 'package:lottie/lottie.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/constants/car_data_constants.dart';
import '../../../core/constants/machinery_trucks_constants.dart';
import '../../../core/widgets/brand_logo_widget.dart';
import '../../../core/widgets/vehicle_images_picker_widget.dart';

class AddAuctionScreen extends StatefulWidget {
  const AddAuctionScreen({super.key});

  @override
  State<AddAuctionScreen> createState() => _AddAuctionScreenState();
}

class _AddAuctionScreenState extends State<AddAuctionScreen> {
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

  String? _selectedCity;

  // Auction State
  final TextEditingController _startPriceController = TextEditingController();
  final TextEditingController _stepValueController = TextEditingController();
  final TextEditingController _depositController = TextEditingController();
  final TextEditingController _mileageController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  DateTime? _startDate;
  bool _startImmediately = true;
  String _durationUnit = 'days'; // 'hours' or 'days'
  int _durationValue = 1;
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
  List<String> _cities = ['طرابلس', 'بنغازي', 'مصراتة', 'الزاوية', 'البيضاء', 'سبها', 'الخمس', 'سرت', 'طبرق', 'زليتن', 'درنة', 'غريان'];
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
    _fetchMetaData();
  }

  @override
  void dispose() {
    _adTitleController.dispose();
    _neighborhoodController.dispose();
    _advertiserNameController.dispose();
    _advertiserPhoneController.dispose();
    _startPriceController.dispose();
    _stepValueController.dispose();
    _depositController.dispose();
    _mileageController.dispose();
    _descriptionController.dispose();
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
          _cities = ['طرابلس', 'بنغازي', 'مصراتة', 'الزاوية', 'البيضاء', 'سبها', 'الخمس', 'سرت', 'طبرق', 'زليتن', 'درنة', 'غريان'];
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

  void _showSuccessAnimation() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Lottie.network(
                'https://assets9.lottiefiles.com/packages/lf20_lk80fpsm.json',
                width: 180,
                height: 180,
                repeat: false,
                errorBuilder: (context, error, stackTrace) => const Icon(Icons.check_circle, color: Colors.green, size: 80),
              ),
              const SizedBox(height: 16),
              const Text(
                'تم إرسال طلب المزاد للمراجعة بنجاح!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.of(context).pop();
        Navigator.of(context).pop();
      }
    });
  }

  Future<void> _pickStartDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now.add(const Duration(hours: 1)),
      firstDate: now.subtract(const Duration(minutes: 5)),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startDate ?? now.add(const Duration(hours: 1))),
    );
    if (pickedTime == null || !mounted) return;
    final combined = DateTime(pickedDate.year, pickedDate.month, pickedDate.day, pickedTime.hour, pickedTime.minute);
    setState(() {
      _startDate = combined;
      _startImmediately = false;
    });
  }

  DateTime _computedStartsAt() => _startImmediately ? DateTime.now() : (_startDate ?? DateTime.now());

  DateTime _computedEndsAt() {
    final start = _computedStartsAt();
    return _durationUnit == 'days'
        ? start.add(Duration(days: _durationValue))
        : start.add(Duration(hours: _durationValue));
  }

  String _formatDateTimeAr(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}/$m/$d — $hh:$mm';
  }

  Future<void> _publishAuction() async {
    if (_selectedBrand == null || _selectedModel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار الماركة والموديل أولاً'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() {
      _isPublishing = true;
    });

    try {
      final startsAt = _computedStartsAt();
      final endsAt = _computedEndsAt();
      final payload = {
        'ad_title': _adTitleController.text.trim().isNotEmpty
            ? _adTitleController.text.trim()
            : '$_selectedBrand $_selectedModel ${_selectedYear ?? "2024"}',
        'make': _selectedBrand,
        'model': _selectedModel,
        'year': int.tryParse(_selectedYear ?? '2024') ?? 2024,
        'mileage': double.tryParse(_mileageController.text.trim()) ?? 0,
        'description': _descriptionController.text.trim(),
        'city': _selectedCity ?? 'طرابلس',
        'country': _selectedCountry ?? 'ليبيا',
        'neighborhood': _neighborhoodController.text.trim(),
        'condition': _selectedCondition ?? 'مستعمل',
        'transmission': _selectedTransmission ?? 'أوتوماتيك',
        'fuel_type': _selectedFuel ?? 'بنزين',
        'body_type': _selectedBody ?? 'سيدان',
        'main_category': _selectedMainCategory,
        'sub_category': _selectedMainCategory == 'heavy_equipment'
            ? (_selectedEquipmentType ?? 'معدات وآلات ثقيلة')
            : (_selectedMainCategory == 'trucks'
                ? (_selectedTruckType ?? 'شاحنات ونقل')
                : (_selectedBody ?? 'سيارات خاصة')),
        'regional_specs': _selectedRegionalSpec,
        'internal_features': _selectedIntFeatures,
        'external_features': _selectedExtFeatures,
        'technical_features': _selectedTechFeatures,
        'allow_similar_ads': _allowSimilarAds,
        'advertiser_info': {
          'name': _advertiserNameController.text.trim(),
          'phone': _advertiserPhoneController.text.trim(),
        },
        'start_price': double.tryParse(_startPriceController.text.trim()) ?? 50000,
        'step_value': double.tryParse(_stepValueController.text.trim()) ?? 2500,
        'deposit_amount': double.tryParse(_depositController.text.trim()) ?? 5000,
        'starts_at': startsAt.toIso8601String(),
        'ends_at': endsAt.toIso8601String(),
        'images': _uploadedImages,
        'advertiser_name': _advertiserNameController.text.trim(),
        'advertiser_phone': _advertiserPhoneController.text.trim(),
      };

      final response = await ApiClient.post('/auctions', data: payload);
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          setState(() => _isPublishing = false);
          _showSuccessAnimation();
        }
        return;
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPublishing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppHelpers.extractErrorMessage(e, 'تعذر إنشاء المزاد، يرجى تسجيل الدخول والتأكد من البيانات')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    if (mounted) {
      setState(() => _isPublishing = false);
    }
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      setState(() {
        _currentStep++;
      });
    } else {
      _publishAuction();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    }
  }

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
                        : Text('${index + 1}', style: TextStyle(color: isActive || isCompleted ? Colors.white : Colors.white54, fontWeight: FontWeight.bold, fontSize: 12)),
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
      case 0: return _buildMainCategoryStep();
      case 1: return _buildBasicInfoStep();
      case 2: return _buildSpecsStep();
      case 3: return _buildFeaturesStep();
      case 4: return _buildAuctionDetailsStep();
      case 5: return _buildImagesAndAdvertiserStep();
      default: return const SizedBox();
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
        _buildStepTitle('المعلومات الأساسية', Icons.directions_car),
        const SizedBox(height: 16),
        
        const Text('عنوان الإعلان', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _buildTextField(_adTitleController, 'مثلاً: للبيع سيارة كيا كادينزا 2012'),
        const SizedBox(height: 16),

        const Text('الموقع', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _buildDropdown('البلد', _countries, _selectedCountry, (val) => setState(() => _selectedCountry = val)),
        const SizedBox(height: 12),
        _buildDropdown('المدينة', _cities, _selectedCity, (val) => setState(() => _selectedCity = val)),
        const SizedBox(height: 12),
        _buildTextField(_neighborhoodController, 'المنطقة أو الحي'),
        const SizedBox(height: 24),

        if (_isLoadingData)
          const Center(child: Padding(padding: EdgeInsets.all(24.0), child: CircularProgressIndicator(color: AppColors.accent)))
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepTitle('المميزات', Icons.star),
        const SizedBox(height: 16),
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
              isSelected ? selectedOptions.remove(option) : selectedOptions.add(option);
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
                if (isSelected) ...[const Icon(Icons.check, color: AppColors.accent, size: 16), const SizedBox(width: 6)],
                Text(option, style: TextStyle(color: isSelected ? AppColors.accent : Colors.white70, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAuctionDetailsStep() {
    final presets = _durationUnit == 'days' ? [1, 2, 3, 5, 7] : [3, 6, 12, 24];
    final startsAt = _computedStartsAt();
    final endsAt = _computedEndsAt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepTitle('تفاصيل المزاد', Icons.gavel),
        const SizedBox(height: 16),

        _buildTextField(_startPriceController, 'السعر الابتدائي للمزاد', suffixText: 'د.ل', isNumber: true),
        const SizedBox(height: 12),
        _buildTextField(_stepValueController, 'قيمة الخطوة الأدنى للمزايدة (مثال: 500)', suffixText: 'د.ل', isNumber: true),
        const SizedBox(height: 12),
        _buildTextField(_depositController, 'قيمة الضمان المطلوبة للدخول', suffixText: 'د.ل', isNumber: true),
        const SizedBox(height: 20),

        // 1. وقت البدء البصري
        const Text('موعد بدء المزاد', style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _startImmediately = true),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
                  decoration: BoxDecoration(
                    color: _startImmediately ? AppColors.accent.withOpacity(0.18) : const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _startImmediately ? AppColors.accent : Colors.white12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bolt_rounded, size: 17, color: _startImmediately ? AppColors.accent : Colors.white54),
                      const SizedBox(width: 5),
                      Text(
                        'فور موافقة الإدارة',
                        style: TextStyle(
                          color: _startImmediately ? Colors.white : Colors.white60,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: _pickStartDateTime,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
                  decoration: BoxDecoration(
                    color: !_startImmediately ? AppColors.accent.withOpacity(0.18) : const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: !_startImmediately ? AppColors.accent : Colors.white12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.calendar_month_rounded, size: 17, color: !_startImmediately ? AppColors.accent : Colors.white54),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          !_startImmediately && _startDate != null
                              ? '${_startDate!.month}/${_startDate!.day} ${_startDate!.hour}:${_startDate!.minute.toString().padLeft(2, '0')}'
                              : 'جدولة موعد محدد',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: !_startImmediately ? Colors.white : Colors.white60,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // 2. محدد مدة المزاد البصري (أيام أو ساعات)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('مدة المزاد', style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold)),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => setState(() {
                      _durationUnit = 'hours';
                      if (![3, 6, 12, 24].contains(_durationValue)) _durationValue = 6;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: _durationUnit == 'hours' ? AppColors.accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        'ساعات',
                        style: TextStyle(
                          color: _durationUnit == 'hours' ? Colors.white : Colors.white60,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() {
                      _durationUnit = 'days';
                      if (![1, 2, 3, 5, 7].contains(_durationValue)) _durationValue = 1;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: _durationUnit == 'days' ? AppColors.accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        'أيام',
                        style: TextStyle(
                          color: _durationUnit == 'days' ? Colors.white : Colors.white60,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: presets.map((val) {
            final selected = _durationValue == val;
            final label = _durationUnit == 'days'
                ? (val == 1 ? 'يوم واحد' : (val == 2 ? 'يومان' : '$val أيام'))
                : '$val ساعات';
            return GestureDetector(
              onTap: () => setState(() => _durationValue = val),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: selected ? AppColors.accent : const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: selected ? AppColors.accent : Colors.white12),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // 3. بطاقة المعاينة الزمنية الدقيقة
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.accent.withOpacity(0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.schedule_rounded, color: AppColors.accent, size: 17),
                  const SizedBox(width: 6),
                  Text(
                    _startImmediately ? 'البدء: فور اعتماد الإدارة للمزاد' : 'موعد البدء: ${_formatDateTimeAr(startsAt)}',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.flag_rounded, color: Colors.greenAccent, size: 17),
                  const SizedBox(width: 6),
                  Text(
                    _startImmediately
                        ? 'المدة: $_durationValue ${_durationUnit == 'days' ? 'يوم' : 'ساعة'} من وقت الاعتماد'
                        : 'موعد الانتهاء: ${_formatDateTimeAr(endsAt)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.accent.withOpacity(0.5)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: AppColors.accent, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text('عمولة التطبيق للمشتري: 2% - للبائع: 1%', style: TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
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
          folder: 'auctions',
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
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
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
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(8)),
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
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(selectedItem) ? selectedItem : null,
          hint: Text(hint, style: const TextStyle(color: Colors.white54, fontSize: 14)),
          isExpanded: true,
          dropdownColor: const Color(0xFF1E293B),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54, size: 20),
          style: const TextStyle(color: Colors.white, fontFamily: 'Cairo', fontSize: 14),
          items: items.isEmpty
              ? null
              : items.map((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
          onChanged: items.isEmpty ? null : onChanged,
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
                if (isSelected) ...[const Icon(Icons.check_circle, color: Colors.white, size: 16), const SizedBox(width: 6)],
                Text(option, style: TextStyle(color: isSelected ? Colors.white : Colors.white70, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.gavel_rounded, color: AppColors.accent, size: 22),
            SizedBox(width: 8),
            Text('إضافة مزاد جديد', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18)),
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
            _buildStepIndicator(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero).animate(animation),
                    child: FadeTransition(opacity: animation, child: child),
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
                  child: SingleChildScrollView(child: _buildStepContent()),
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
                                  _currentStep == _totalSteps - 1 ? 'جدولة المزاد' : 'التالي',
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
        ),
      ),
    );
  }
}
