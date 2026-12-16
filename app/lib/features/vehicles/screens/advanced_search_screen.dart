import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/car_data_constants.dart';
import '../../../core/constants/machinery_trucks_constants.dart';
import '../../../core/widgets/brand_logo_widget.dart';
import '../../ads/screens/ad_details_screen.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../auctions/screens/auction_detail_screen.dart';
import '../../rentals/screens/rental_details_screen.dart';
import 'package:dio/dio.dart';

class AdvancedSearchScreen extends StatefulWidget {
  final String? initialType;
  final String? selectedType;
  final String? selectedBrand;

  const AdvancedSearchScreen({
    super.key,
    this.initialType,
    this.selectedType,
    this.selectedBrand,
  });

  @override
  State<AdvancedSearchScreen> createState() => _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  // فلاتر البحث المطلوبة
  String _dealType = 'all'; // 'all', 'sale', 'rental', 'auction'
  String _mainCategory = 'all'; // 'all', 'private_cars', 'trucks', 'heavy_equipment'
  String? _selectedBrand;
  String? _selectedModel;
  String? _selectedCity;
  String? _selectedCondition;
  RangeValues _priceRange = const RangeValues(100, 500000);

  bool _isSaved = false;
  bool _isSearching = false;
  bool _showResults = false;

  List<dynamic> _brandsData = [];
  List<String> _brands = [];
  List<String> _models = [];
  List<String> _cities = [];
  List<dynamic> _searchResults = [];

  final List<String> _conditions = ['الكل', 'جديد', 'مستعمل'];

  @override
  void initState() {
    super.initState();
    final type = widget.selectedType ?? widget.initialType;
    if (type != null) {
      _dealType = type;
    }
    if (widget.selectedBrand != null) {
      _selectedBrand = widget.selectedBrand;
      _models = CarDataConstants.getModelsForBrand(_selectedBrand);
    }
    _fetchMetaData();
  }

  Future<void> _fetchMetaData() async {
    try {
      final dio = Dio(BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        headers: ApiConstants.defaultHeaders,
        connectTimeout: const Duration(seconds: 8),
      ));

      final brandsRes = await dio.get('/metadata/brands');
      final citiesRes = await dio.get('/metadata/cities');

      if (mounted) {
        setState(() {
          _brandsData = brandsRes.data;
          _brands = _brandsData.map((b) => b['name'].toString()).toList();
          _cities = (citiesRes.data as List).map((c) => c['name'].toString()).toList();
          if (_selectedBrand != null && _selectedBrand!.isNotEmpty) {
            _models = _extractModelsForBrand(_selectedBrand);
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _brandsData = CarDataConstants.getInitialBrandsData();
          _brands = CarDataConstants.brands;
          _cities = ['طرابلس', 'مصراتة', 'بنغازي', 'الزاوية', 'زليتن', 'الخمس', 'البيضاء', 'طبرق', 'سبها', 'سرت', 'غريان', 'درنة', 'صبراتة'];
          if (_selectedBrand != null && _selectedBrand!.isNotEmpty) {
            _models = _extractModelsForBrand(_selectedBrand);
          }
        });
      }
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

  void _onCategoryFilterChanged(String cat) {
    setState(() {
      _mainCategory = cat;
      _selectedBrand = null;
      _selectedModel = null;
      _models = [];
      if (cat == 'trucks') {
        _brands = MachineryTrucksConstants.truckBrands;
      } else if (cat == 'heavy_equipment') {
        _brands = MachineryTrucksConstants.equipmentManufacturers;
      } else if (cat == 'private_cars') {
        _brands = CarDataConstants.brands;
      } else {
        _brands = [...CarDataConstants.brands, ...MachineryTrucksConstants.truckBrands, ...MachineryTrucksConstants.equipmentManufacturers];
      }
    });
  }

  void _onBrandChanged(String? brandName) {
    setState(() {
      _selectedBrand = brandName;
      _selectedModel = null;
      if (brandName != null && brandName.trim().isNotEmpty) {
        if (_mainCategory == 'trucks') {
          _models = MachineryTrucksConstants.getTruckModelsForBrand(brandName);
        } else if (_mainCategory == 'heavy_equipment') {
          _models = MachineryTrucksConstants.getModelsForEquipmentAndManufacturer(null, brandName);
        } else {
          _models = _extractModelsForBrand(brandName);
          if (_models.isEmpty) {
            _models = MachineryTrucksConstants.getTruckModelsForBrand(brandName);
          }
          if (_models.isEmpty) {
            _models = MachineryTrucksConstants.getModelsForEquipmentAndManufacturer(null, brandName);
          }
        }
      } else {
        _models = [];
      }
    });
  }

  Future<void> _executeSearch() async {
    setState(() {
      _isSearching = true;
    });

    try {
      final queryParams = <String, dynamic>{
        'min_price': _priceRange.start,
        'max_price': _priceRange.end,
      };

      if (_dealType != 'all') {
        queryParams['type'] = _dealType;
      }

      if (_mainCategory != 'all') {
        queryParams['main_category'] = _mainCategory;
      }
      if (_selectedBrand != null && _selectedBrand!.isNotEmpty) {
        queryParams['make'] = _selectedBrand;
      }
      if (_selectedModel != null && _selectedModel!.isNotEmpty) {
        queryParams['model'] = _selectedModel;
      }
      if (_selectedCity != null && _selectedCity!.isNotEmpty) {
        queryParams['city'] = _selectedCity;
      }
      if (_selectedCondition != null && _selectedCondition != 'الكل') {
        queryParams['condition'] = _selectedCondition;
      }

      final response = await ApiClient.get('/vehicles', queryParameters: queryParams);

      if (response.statusCode == 200 && response.data != null) {
        final list = response.data['data'] ?? response.data;
        if (mounted) {
          setState(() {
            _searchResults = list is List ? list : [];
            _isSearching = false;
            _showResults = true;
          });
          return;
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
        _showResults = true;
      });
    }
  }

  void _resetSearch() {
    setState(() {
      _showResults = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: Text(
          _showResults ? 'نتائج البحث (${_searchResults.length})' : 'البحث المتقدم والفلاتر',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white, size: 20),
        centerTitle: true,
        actions: [
          if (_showResults)
            IconButton(
              icon: const Icon(Icons.tune, color: AppColors.accent),
              tooltip: 'تعديل الفلاتر',
              onPressed: _resetSearch,
            )
          else
            IconButton(
              icon: Icon(_isSaved ? Icons.bookmark : Icons.bookmark_border, color: AppColors.accent),
              tooltip: 'حفظ البحث',
              onPressed: () {
                setState(() => _isSaved = !_isSaved);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(_isSaved ? 'تم حفظ معايير البحث بنجاح' : 'تم إزالة البحث'),
                    backgroundColor: const Color(0xFF1E293B),
                  ),
                );
              },
            ),
        ],
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _isSearching
              ? _buildSearchingAnimation()
              : _showResults
                  ? _buildResultsView()
                  : _buildFiltersView(),
        ),
      ),
    );
  }

  Widget _buildSearchingAnimation() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          CircularProgressIndicator(color: AppColors.accent, strokeWidth: 3),
          SizedBox(height: 20),
          Text(
            'جاري البحث والفلترة في قاعدة البيانات...',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. فلتر نوع العملية المطلوب (بيع / إيجار / مزاد)
          const Text(
            'نوع العرض والعملية',
            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildDealTypeCard('الكل', 'all', Icons.grid_view),
              const SizedBox(width: 8),
              _buildDealTypeCard('للبيع', 'sale', Icons.shopping_bag_outlined),
              const SizedBox(width: 8),
              _buildDealTypeCard('للإيجار', 'rental', Icons.key_outlined),
              const SizedBox(width: 8),
              _buildDealTypeCard('مزاد', 'auction', Icons.gavel_outlined),
            ],
          ),

          const SizedBox(height: 18),

          // 2. فلتر القسم الرئيسي (سيارات، شاحنات، معدات وآلات)
          const Text(
            'القسم والتصنيف',
            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildCategoryFilterChip('الكل', 'all', Icons.grid_view),
                const SizedBox(width: 8),
                _buildCategoryFilterChip('سيارات خاصة', 'private_cars', Icons.directions_car),
                const SizedBox(width: 8),
                _buildCategoryFilterChip('شاحنات', 'trucks', Icons.local_shipping),
                const SizedBox(width: 8),
                _buildCategoryFilterChip('معدات وآلات', 'heavy_equipment', Icons.precision_manufacturing),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 3. كرت الفلاتر
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E232E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _mainCategory == 'trucks'
                          ? Icons.local_shipping
                          : (_mainCategory == 'heavy_equipment'
                              ? Icons.precision_manufacturing
                              : Icons.directions_car),
                      color: AppColors.accent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _mainCategory == 'trucks'
                          ? 'تفاصيل الشاحنة والموقع'
                          : (_mainCategory == 'heavy_equipment'
                              ? 'تفاصيل المعدة والموقع'
                              : 'نوع السيارة والموقع'),
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // الماركة بالشعار الرسمي
                _buildBrandDropdown(),
                const SizedBox(height: 12),

                // الموديل بالتحديد
                _buildDropdown(_selectedBrand == null ? 'اختر الماركة أولاً' : (_models.isEmpty ? 'لا توجد موديلات متاحة' : 'اختر الموديل'), _models, _selectedModel, (val) => setState(() => _selectedModel = val)),
                const SizedBox(height: 12),

                // الموقع
                _buildDropdown('الموقع (المدينة)', _cities, _selectedCity, (val) => setState(() => _selectedCity = val)),
                const SizedBox(height: 12),

                // الحالة
                _buildDropdown('الحالة', _conditions, _selectedCondition, (val) => setState(() => _selectedCondition = val)),
                const SizedBox(height: 24),

                // نطاق السعر
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('نطاق السعر', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                    Text(
                      '${_priceRange.start.round()} - ${_priceRange.end.round()} د.ل',
                      style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
                RangeSlider(
                  values: _priceRange,
                  min: 0,
                  max: 1000000,
                  divisions: 100,
                  activeColor: AppColors.accent,
                  inactiveColor: Colors.white12,
                  onChanged: (vals) => setState(() => _priceRange = vals),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // زر البحث
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _executeSearch,
              icon: const Icon(Icons.search, color: Colors.white),
              label: const Text('تنفيذ البحث وعرض النتائج', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildCategoryFilterChip(String label, String value, IconData icon) {
    final isSelected = _mainCategory == value;
    return GestureDetector(
      onTap: () => _onCategoryFilterChanged(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : const Color(0xFF1E232E),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSelected ? AppColors.accent : Colors.white12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? Colors.white : Colors.white70),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDealTypeCard(String title, String value, IconData icon) {
    final isSelected = _dealType == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _dealType = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.accent : const Color(0xFF1E232E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? AppColors.accent : Colors.white12),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? Colors.white : Colors.white70, size: 20),
              const SizedBox(height: 6),
              Text(
                title,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white70,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrandDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF151921),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedBrand,
          hint: const Row(
            children: [
              Icon(Icons.directions_car, color: AppColors.accent, size: 20),
              SizedBox(width: 8),
              Text('اختر الماركة', style: TextStyle(color: Colors.white54, fontSize: 14)),
            ],
          ),
          isExpanded: true,
          dropdownColor: const Color(0xFF151921),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          items: _brands.map((brandName) {
            return DropdownMenuItem<String>(
              value: brandName,
              child: Row(
                children: [
                  BrandLogoWidget(brandName: brandName, size: 24),
                  const SizedBox(width: 10),
                  Text(brandName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
        color: const Color(0xFF151921),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(selectedItem) ? selectedItem : null,
          hint: Text(hint, style: const TextStyle(color: Colors.white54, fontSize: 14)),
          isExpanded: true,
          dropdownColor: const Color(0xFF151921),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          items: items.isEmpty
              ? null
              : items.map((val) => DropdownMenuItem(value: val, child: Text(val))).toList(),
          onChanged: items.isEmpty ? null : onChanged,
        ),
      ),
    );
  }

  Widget _buildResultsView() {
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, color: Colors.white38, size: 60),
            const SizedBox(height: 16),
            const Text('لا توجد نتائج مطابقة لمعايير البحث الحالية', style: TextStyle(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _resetSearch,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
              child: const Text('تعديل الفلاتر', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final item = Map<String, dynamic>.from(_searchResults[index]);
        final title = item['ad_title']?.toString() ?? '${item['make']} ${item['model']} ${item['year']}';
        final make = item['make']?.toString() ?? '';
        final price = item['price'] ?? 0;
        final isAuction = item['is_auction'] == true || item['is_auction'] == 1;
        final isRental = item['is_for_rent'] == true || item['is_for_rent'] == 1;
        final location = item['city'] ?? item['neighborhood'] ?? item['country'] ?? 'طرابلس';
        final imgUrl = AppHelpers.getFirstVehicleImage(item);

        return GestureDetector(
          onTap: () {
            if (isAuction) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => AuctionDetailScreen(auction: item, auctionId: item['id'])),
              );
            } else if (isRental) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (c) => RentalDetailsScreen(
                    carData: Map<String, dynamic>.from(item),
                  ),
                ),
              );
            } else {
              Navigator.push(context, MaterialPageRoute(builder: (c) => AdDetailsScreen(vehicleId: item['id'] ?? 1, vehicleData: item)));
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E232E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: [
                AppCachedImage(
                  imageUrl: imgUrl,
                  width: 90,
                  height: 70,
                  showWatermark: true,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          BrandLogoWidget(brandName: make, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined, color: Colors.white54, size: 14),
                          const SizedBox(width: 4),
                          Text(location, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isAuction
                                  ? Colors.redAccent.withOpacity(0.2)
                                  : (isRental ? Colors.blue.withOpacity(0.2) : Colors.green.withOpacity(0.2)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isAuction ? 'مزاد' : (isRental ? 'إيجار' : 'بيع'),
                              style: TextStyle(
                                color: isAuction ? Colors.redAccent : (isRental ? Colors.blueAccent : Colors.greenAccent),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$price د.ل',
                        style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
