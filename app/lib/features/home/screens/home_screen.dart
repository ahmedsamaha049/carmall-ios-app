import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/utils/auction_time_helper.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/success_feedback_dialog.dart';
import '../../auctions/screens/live_auction_room.dart';
import '../../auctions/screens/auction_detail_screen.dart';
import '../../ads/screens/ad_details_screen.dart';
import '../../dealers/screens/dealers_screen.dart';
import '../../dealers/screens/dealer_details_screen.dart';
import '../../rentals/screens/rental_details_screen.dart';
import '../../vehicles/screens/advanced_search_screen.dart';
import '../../../core/widgets/brand_logo_widget.dart';
import '../../ads/screens/request_offers_screen.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/services/favorites_service.dart';
import '../../../core/services/push_notification_service.dart';
import '../../profile/screens/notifications_screen.dart';
import '../../../core/services/location_service.dart';
import '../../ads/screens/favorites_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedDealType = 'all';
  String? _selectedBrand;
  List<dynamic> _carRequests = [];
  List<dynamic> _showrooms = [];
  List<dynamic> _featuredAuctions = [];
  List<dynamic> _saleVehicles = [];
  List<dynamic> _rentalVehicles = [];
  bool _isLoadingRequests = true;
  bool _isLoadingHome = true;
  List<String> _homeBrands = [
    'هيونداي', 'كيا', 'تويوتا', 'مرسيدس بنز', 'بي إم دبليو', 'نيسان',
    'ميتسوبيشي', 'شفروليه', 'فورد', 'جيب', 'بيجو', 'رينو',
    'هوندا', 'مازدا', 'دودج', 'جي إم سي', 'لكزس', 'أوبل',
    'سوزوكي', 'أودي', 'فيات', 'إم جي', 'هافال', 'جيلي',
    'غريت وول', 'سانج يونغ', 'رام', 'سكودا', 'سيات', 'لاند روفر',
    'رينج روفر', 'بورش', 'كرايسلر', 'كاديلاك', 'إنفينيتي', 'سوبارو',
    'ميني', 'هامر', 'لنكولن', 'جاكوار', 'جينيسيس', 'ألفا روميو',
    'تسلا', 'مازيراتي', 'بنتلي', 'رولز رويس', 'فيراري', 'لامبورغيني'
  ];

  @override
  void initState() {
    super.initState();
    _loadAllHomeData();
  }

  Future<void> _loadAllHomeData() async {
    await Future.wait([
      _fetchBrands(),
      _fetchCarRequests(),
      _fetchShowrooms(),
      _fetchFeaturedAuctions(),
      _fetchSaleVehicles(),
      _fetchRentals(),
    ]);
    if (mounted) setState(() => _isLoadingHome = false);
  }

  Future<void> _fetchBrands() async {
    try {
      final res = await ApiClient.get('/metadata/brands');
      if (res.statusCode == 200 && res.data is List && mounted) {
        final fetched = (res.data as List).map((b) => b['name'].toString()).toList();
        if (fetched.isNotEmpty) {
          setState(() => _homeBrands = fetched);
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchShowrooms() async {
    try {
      final res = await ApiClient.get('/showrooms', queryParameters: {'per_page': 10});
      if (res.statusCode == 200 && res.data['data'] is List && mounted) {
        setState(() => _showrooms = List<dynamic>.from(res.data['data']));
      }
    } catch (_) {}
  }

  Future<void> _fetchFeaturedAuctions() async {
    try {
      final res = await ApiClient.get('/auctions', queryParameters: {'per_page': 5});
      if (res.statusCode == 200 && res.data['data'] is List && mounted) {
        setState(() => _featuredAuctions = List<dynamic>.from(res.data['data']));
      }
    } catch (_) {}
  }

  Future<void> _fetchSaleVehicles() async {
    try {
      final res = await ApiClient.get('/vehicles', queryParameters: {'type': 'sale', 'per_page': 10});
      if (res.statusCode == 200 && res.data['data'] is List && mounted) {
        setState(() => _saleVehicles = List<dynamic>.from(res.data['data']));
      }
    } catch (_) {}
  }

  Future<void> _fetchRentals() async {
    try {
      final res = await ApiClient.get('/rentals', queryParameters: {'per_page': 10});
      if (res.statusCode == 200 && res.data['data'] is List && mounted) {
        setState(() => _rentalVehicles = List<dynamic>.from(res.data['data']));
      }
    } catch (_) {}
  }

  Future<void> _fetchCarRequests() async {
    try {
      final res = await ApiClient.get('/car-requests');
      if (res.statusCode == 200 && res.data['data'] != null && mounted) {
        setState(() {
          _carRequests = List<dynamic>.from(res.data['data']);
          _isLoadingRequests = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoadingRequests = false);
    }
  }

  void _showCountryPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'اختر الدولة والعملة',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: SettingsService.availableCountries.length,
                    separatorBuilder: (_, __) => const Divider(color: AppColors.borderLight),
                    itemBuilder: (context, index) {
                      final c = SettingsService.availableCountries[index];
                      final isSelected = SettingsService.countryNotifier.value['code'] == c['code'];
                      return ListTile(
                        leading: Text(c['flag'] ?? '', style: const TextStyle(fontSize: 26)),
                        title: Text(
                          c['name_ar'] ?? '',
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          'العملة: ${c['currency_ar']} (${c['currency_en']})',
                          style: GoogleFonts.cairo(color: Colors.white54, fontSize: 12),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle_rounded, color: AppColors.accent)
                            : null,
                        onTap: () {
                          SettingsService.setCountry(c);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('تم تغيير الدولة إلى ${c['name_ar']} بنجاح', style: GoogleFonts.cairo()),
                              duration: const Duration(seconds: 2),
                              backgroundColor: Colors.green.shade800,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.accent,
          onRefresh: _loadAllHomeData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              // Top Bar: Country Selector + Brand Logo + Favorites Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Libyan City & GPS Location Chip
                    ValueListenableBuilder<String>(
                      valueListenable: LocationService.currentCityNotifier,
                      builder: (context, cityName, _) {
                        return ValueListenableBuilder<bool>(
                          valueListenable: LocationService.isAutoGpsNotifier,
                          builder: (context, isAutoGps, _) {
                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _showLibyanCityPicker(context),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceLight,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isAutoGps ? AppColors.accent.withOpacity(0.7) : AppColors.borderLight,
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Text(
                                      '🇱🇾',
                                      style: TextStyle(fontSize: 15),
                                    ),
                                    const SizedBox(width: 5),
                                    Icon(
                                      isAutoGps ? Icons.my_location_rounded : Icons.location_on_rounded,
                                      color: isAutoGps ? AppColors.accent : Colors.white70,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      cityName,
                                      style: GoogleFonts.cairo(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54, size: 16),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),

                    // Centered Logo
                    Image.asset(
                      'assets/logo.png',
                      width: 120,
                      fit: BoxFit.contain,
                    ),

                    // Notification 3D Bell + Favorites Row
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ValueListenableBuilder<int>(
                          valueListenable: PushNotificationService.unreadCountNotifier,
                          builder: (context, unreadCount, _) {
                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const NotificationsScreen()),
                                );
                                PushNotificationService.refreshUnreadCount();
                              },
                              child: Container(
                                height: 38,
                                width: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceLight,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.borderLight, width: 1.0),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Image.asset(
                                      'assets/icons/3d/bell_3d.png',
                                      width: 24,
                                      height: 24,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => const Icon(Icons.notifications_rounded, color: AppColors.accent, size: 20),
                                    ),
                                    if (unreadCount > 0)
                                      Positioned(
                                        top: 3,
                                        right: 3,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                          decoration: const BoxDecoration(
                                            color: Colors.redAccent,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            unreadCount > 9 ? '9+' : '$unreadCount',
                                            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 6),
                        // Favorites Button with Real-time Count Badge
                        ValueListenableBuilder<List<Map<String, dynamic>>>(
                          valueListenable: FavoritesService.favoritesNotifier,
                          builder: (context, favorites, _) {
                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const FavoritesScreen()),
                                );
                              },
                              child: Container(
                                height: 38,
                                width: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceLight,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.borderLight, width: 1.0),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    const Icon(
                                      Icons.favorite_rounded,
                                      color: Colors.redAccent,
                                      size: 20,
                                    ),
                                    if (favorites.isNotEmpty)
                                      Positioned(
                                        top: 4,
                                        right: 4,
                                        child: Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: const BoxDecoration(
                                            color: AppColors.accent,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                                      child: Text(
                                        '${favorites.length}',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Search Bar & Filter Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const AdvancedSearchScreen()),
                          );
                        },
                        child: Container(
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.borderLight,
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.search_rounded,
                                  color: AppColors.accent,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'ابحث عن مركبة أو معرض أو مزاد...',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.55),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.04),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                                ),
                                child: const Icon(
                                  Icons.mic_none_rounded,
                                  size: 16,
                                  color: Colors.white38,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const AdvancedSearchScreen()),
                        );
                      },
                      child: Container(
                        height: 52,
                        width: 52,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.18),
                            width: 1.0,
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.tune_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // مسافة فاصلة ومريحة بين شريط البحث وشريط الماركات
              const SizedBox(height: 14),

              // 🌟 شريط الاختيار السريع للماركات (مباشرة أسفل شريط البحث)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.flash_on_rounded, color: AppColors.accent, size: 16),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'اختيار سريع حسب الماركة',
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    if (_selectedBrand != null)
                      InkWell(
                        onTap: () => setState(() => _selectedBrand = null),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.redAccent.withOpacity(0.4)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.close_rounded, color: Colors.redAccent, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                'إلغاء التصفية',
                                style: GoogleFonts.cairo(
                                  color: Colors.redAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const AdvancedSearchScreen()),
                          );
                        },
                        child: Text(
                          'عرض الكل',
                          style: GoogleFonts.cairo(
                            color: AppColors.accent,
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // قائمة الماركات الأفقية المميزة للاختيار السريع
              SizedBox(
                height: 86,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: _homeBrands.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _buildAllBrandsCard(context);
                    }
                    final brandName = _homeBrands[index - 1];
                    return _buildBrandCard(context, brandName);
                  },
                ),
              ),

              // بانر التصفية الحصرية النشط عند اختيار ماركة
              if (_selectedBrand != null) ...[
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.accent.withOpacity(0.2),
                          const Color(0xFF1E232E),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.accent.withOpacity(0.5), width: 1.2),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            BrandLogoWidget(brandName: _selectedBrand!, size: 24),
                            const SizedBox(width: 10),
                            Text(
                              'يتم الآن عرض كل ما يخص $_selectedBrand فقط',
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: () => setState(() => _selectedBrand = null),
                          child: const Icon(Icons.close_rounded, color: Colors.white70, size: 20),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Deal Type Selector (الكل / للبيع / للإيجار / مزادات)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    _buildDealTypeChip(
                      label: 'الكل',
                      icon: Icons.grid_view_rounded,
                      typeKey: 'all',
                    ),
                    const SizedBox(width: 8),
                    _buildDealTypeChip(
                      label: 'للبيع',
                      icon: Icons.directions_car_filled_rounded,
                      typeKey: 'sale',
                    ),
                    const SizedBox(width: 8),
                    _buildDealTypeChip(
                      label: 'للإيجار',
                      icon: Icons.key_rounded,
                      typeKey: 'rental',
                    ),
                    const SizedBox(width: 8),
                    _buildDealTypeChip(
                      label: 'مزادات',
                      icon: Icons.gavel_rounded,
                      typeKey: 'auction',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Showrooms Section
              _buildSectionHeader(
                context, 
                title: 'المعارض والوكلاء', 
                actionText: 'عرض جميع التجار',
                onActionPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const DealersScreen()),
                  );
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 145,
                child: _showrooms.isEmpty
                    ? (_isLoadingHome
                        ? const HorizontalCardsShimmer(count: 3, cardWidth: 140, cardHeight: 140)
                        : const Center(
                            child: Text(
                              'لا توجد معارض متاحة حالياً',
                              style: TextStyle(color: Colors.white54, fontSize: 13),
                            ),
                          ))
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        itemCount: _showrooms.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 14),
                        itemBuilder: (context, idx) {
                          final showroom = Map<String, dynamic>.from(_showrooms[idx]);
                          return _buildShowroomCard(context, showroom);
                        },
                      ),
              ),

              const SizedBox(height: 32),

              // Requested Cars Section (السيارات المطلوبة)
              _buildRequestedCarsSection(),

              const SizedBox(height: 32),

              // Auctions Section (بيانات حقيقية من MySQL)
              _buildSectionHeader(context, title: 'أحدث المزادات المميزة'),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: _buildRealFeaturedAuctionCard(context),
              ),

              const SizedBox(height: 32),

              // Latest Sale Vehicles Section (بيانات حقيقية من MySQL)
              _buildSectionHeader(
                context,
                title: 'أحدث السيارات المعروضة للبيع',
                actionText: 'عرض الكل',
                onActionPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AdvancedSearchScreen(initialType: 'sale')),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildSaleVehiclesSection(context),

              const SizedBox(height: 32),

              // Rentals Section (بيانات حقيقية من MySQL)
              _buildSectionHeader(context, title: 'سيارات قابلة للتأجير'),
              const SizedBox(height: 16),
              SizedBox(
                height: 225,
                child: _rentalVehicles.isEmpty
                    ? (_isLoadingHome
                        ? const HorizontalCardsShimmer(count: 3, cardWidth: 205, cardHeight: 220)
                        : const Center(
                            child: Text(
                              'لا توجد سيارات متاحة للإيجار حالياً',
                              style: TextStyle(color: Colors.white54, fontSize: 13),
                            ),
                          ))
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        itemCount: _rentalVehicles.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 14),
                        itemBuilder: (context, idx) {
                          final rental = Map<String, dynamic>.from(_rentalVehicles[idx]);
                          return _buildRentalCard(context, rental);
                        },
                      ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildSaleVehiclesSection(BuildContext context) {
    final items = _selectedBrand != null
        ? _saleVehicles.where((v) => (v['make']?.toString() ?? '') == _selectedBrand).toList()
        : _saleVehicles;

    if (items.isEmpty) {
      if (_isLoadingHome) {
        return const HorizontalCardsShimmer(count: 3, cardWidth: 210, cardHeight: 225);
      }
      return const SizedBox(
        height: 90,
        child: Center(
          child: Text(
            'لا توجد سيارات معروضة للبيع حالياً',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ),
      );
    }

    return SizedBox(
      height: 230,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, idx) {
          final vehicle = Map<String, dynamic>.from(items[idx]);
          final imgUrl = AppHelpers.getFirstVehicleImage(vehicle);
          final title = (vehicle['ad_title'] ?? '${vehicle['make'] ?? ''} ${vehicle['model'] ?? ''} ${vehicle['year'] ?? ''}').toString().trim();
          final city = (vehicle['city'] ?? vehicle['neighborhood'] ?? 'ليبيا').toString();
          final price = vehicle['price'] ?? 0;

          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdDetailsScreen(
                    vehicleId: int.tryParse(vehicle['id'].toString()) ?? 0,
                    vehicleData: vehicle,
                  ),
                ),
              );
            },
            child: Container(
              width: 210,
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                    child: SizedBox(
                      height: 128,
                      width: double.infinity,
                      child: AppCachedImage(
                        imageUrl: imgUrl,
                        width: 210,
                        height: 128,
                        fit: BoxFit.cover,
                        showWatermark: true,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$price د.ل',
                              style: GoogleFonts.cairo(color: AppColors.accent, fontSize: 13.5, fontWeight: FontWeight.bold),
                            ),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined, color: Colors.white54, size: 13),
                                const SizedBox(width: 2),
                                Text(city, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, {required String title, String? actionText, VoidCallback? onActionPressed}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (actionText != null)
            ElevatedButton.icon(
              onPressed: onActionPressed,
              icon: const Icon(Icons.storefront, color: Colors.white, size: 16),
              label: Text(
                actionText,
                style: const TextStyle(
                  color: Colors.white, 
                  fontSize: 12, 
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Almarai'
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 0,
              ),
            )
          else
            const SizedBox(),
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildShowroomCard(BuildContext context, Map<String, dynamic> showroom) {
    final name = showroom['name']?.toString() ?? 'معرض';
    final logo = AppHelpers.resolveMediaUrl(showroom['logo_url'] ?? showroom['logo']);
    final vehiclesCount = showroom['vehicles_count'] ?? 0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DealerDetailsScreen(
              showroomId: showroom['id'],
              dealerName: name,
              dealerLogo: logo,
            ),
          ),
        );
      },
      child: Container(
        width: 130,
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight, width: 0.8),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1E232E),
                border: Border.all(color: AppColors.accent.withOpacity(0.4)),
              ),
              child: ClipOval(
                child: logo.isNotEmpty
                    ? AppCachedImage(imageUrl: logo, width: 58, height: 58, fit: BoxFit.cover)
                    : const Icon(Icons.storefront_rounded, color: AppColors.accent, size: 28),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              name,
              style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              '$vehiclesCount سيارة',
              style: const TextStyle(color: AppColors.accent, fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRealFeaturedAuctionCard(BuildContext context) {
    final filtered = _selectedBrand != null
        ? _featuredAuctions.where((a) => (a['vehicle']?['make']?.toString() ?? '') == _selectedBrand).toList()
        : _featuredAuctions;

    if (filtered.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Center(
          child: Text(
            _isLoadingHome ? 'جاري تحميل المزادات...' : 'لا توجد مزادات نشطة حالياً',
            style: const TextStyle(color: Colors.white54, fontSize: 13.5),
          ),
        ),
      );
    }

    final auction = Map<String, dynamic>.from(filtered.first);
    final vehicle = (auction['vehicle'] is Map) ? Map<String, dynamic>.from(auction['vehicle']) : <String, dynamic>{};
    final carName = vehicle['ad_title']?.toString() ?? '${vehicle['make'] ?? ''} ${vehicle['model'] ?? ''} ${vehicle['year'] ?? ''}'.trim();
    final make = vehicle['make']?.toString() ?? '';
    final city = vehicle['city']?.toString() ?? vehicle['neighborhood']?.toString() ?? 'طرابلس';
    final imgUrl = AppHelpers.getFirstVehicleImage(vehicle);
    final currentBid = auction['current_bid'] ?? auction['highest_bid'] ?? auction['start_price'] ?? 0;
    final isLive = auction['status'] == 'live' || auction['is_live'] == true;

    final isUpcoming = auction['status'] == 'upcoming' || auction['is_upcoming'] == true;
    final initialRem = AuctionTimeHelper.initialRemainingFromAuction(auction, isUpcoming: isUpcoming);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 180,
            child: AppCachedImage(imageUrl: imgUrl, height: 180, width: double.infinity, fit: BoxFit.cover, showWatermark: true),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.accent.withOpacity(0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on_outlined, color: AppColors.accent, size: 13),
                          const SizedBox(width: 4),
                          Text(city, style: GoogleFonts.cairo(color: AppColors.accent, fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    if (make.isNotEmpty)
                      Row(
                        children: [
                          BrandLogoWidget(brandName: make, size: 20),
                          const SizedBox(width: 6),
                          Text(make, style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  carName,
                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.timer, color: Colors.redAccent, size: 16),
                          const SizedBox(width: 4),
                          LiveAuctionCountdown(
                            initialDuration: initialRem,
                            prefix: isUpcoming ? 'يبدأ: ' : '',
                            finishedText: isUpcoming ? 'بدأ الآن' : 'انتهى',
                            style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('المزايدة الحالية', style: TextStyle(color: Colors.white54, fontSize: 12)),
                        Text('$currentBid د.ل', style: const TextStyle(color: AppColors.accent, fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (isLive) {
                      final ok = await AppHelpers.requireAuth(context, actionName: 'دخول غرفة المزاد المباشر');
                      if (!ok || !context.mounted) return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => isLive
                            ? LiveAuctionRoom(auctionData: auction)
                            : AuctionDetailScreen(auction: auction, auctionId: auction['id']),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.gavel, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          isLive ? 'دخول غرفة المزاد المباشر' : 'عرض تفاصيل المزاد',
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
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
    );
  }

  Widget _buildDealTypeChip({
    required String label,
    required IconData icon,
    required String typeKey,
  }) {
    final bool isSelected = _selectedDealType == typeKey;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedDealType = typeKey;
          });
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AdvancedSearchScreen(
                selectedType: typeKey == 'all' ? null : typeKey,
              ),
            ),
          );
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [Color(0xFFFF7A00), Color(0xFFFF5500)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isSelected ? null : const Color(0xFF1B202B),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? Colors.white.withOpacity(0.25)
                  : Colors.white.withOpacity(0.08),
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: isSelected ? Colors.white : Colors.white54,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white70,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAllBrandsCard(BuildContext context) {
    final bool isSelected = _selectedBrand == null;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedBrand = null;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 74,
        margin: const EdgeInsets.only(left: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent.withOpacity(0.18) : const Color(0xFF1E232E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.accent : Colors.white12,
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.accent.withOpacity(0.35),
                    blurRadius: 10,
                    spreadRadius: 1,
                  )
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.accent : Colors.white10,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.grid_view_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(height: 6),
            Text(
              'الكل',
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandCard(BuildContext context, String brandName) {
    final bool isSelected = _selectedBrand == brandName;
    return GestureDetector(
      onTap: () {
        setState(() {
          if (_selectedBrand == brandName) {
            _selectedBrand = null;
          } else {
            _selectedBrand = brandName;
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 76,
        margin: const EdgeInsets.only(left: 10),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent.withOpacity(0.18) : const Color(0xFF1E232E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.accent : Colors.white12,
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.accent.withOpacity(0.35),
                    blurRadius: 10,
                    spreadRadius: 1,
                  )
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BrandLogoWidget(brandName: brandName, size: 34),
            const SizedBox(height: 6),
            Text(
              brandName,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showLibyanCityPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151921),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetContext, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.75,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded, color: AppColors.accent, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            'تحديد المدينة في ليبيا',
                            style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white54),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // زر التحديد التلقائي عبر GPS
                  ValueListenableBuilder<bool>(
                    valueListenable: LocationService.isLocatingNotifier,
                    builder: (context, isLocating, _) {
                      return InkWell(
                        onTap: isLocating
                            ? null
                            : () async {
                                setModalState(() {});
                                final detected = await LocationService.detectLocationAuto();
                                if (context.mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          const Icon(Icons.my_location_rounded, color: Colors.white, size: 20),
                                          const SizedBox(width: 8),
                                          Text('تم تحديد موقعك بنجاح: $detected (GPS)', style: GoogleFonts.cairo()),
                                        ],
                                      ),
                                      backgroundColor: AppColors.accent,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.accent.withOpacity(0.25),
                                AppColors.accent.withOpacity(0.08),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.accent, width: 1.2),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              isLocating
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.my_location_rounded, color: AppColors.accent, size: 20),
                              const SizedBox(width: 10),
                              Text(
                                isLocating ? 'جارٍ تحديد موقعك عبر GPS...' : 'تحديد موقعي تلقائياً عبر GPS الهاتف',
                                style: GoogleFonts.cairo(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'أو اختر مدينتك يدوياً لعرض الأقرب لك:',
                    style: GoogleFonts.cairo(color: Colors.white54, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.builder(
                      itemCount: LocationService.libyanCities.length,
                      itemBuilder: (context, index) {
                        final city = LocationService.libyanCities[index];
                        final isSelected = LocationService.currentCityNotifier.value == city.name;
                        return InkWell(
                          onTap: () {
                            LocationService.setCityManually(city.name);
                            Navigator.pop(ctx);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.accent.withOpacity(0.15) : AppColors.surfaceLight,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? AppColors.accent : Colors.white10,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.location_city_rounded,
                                      color: isSelected ? AppColors.accent : Colors.white54,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      city.name,
                                      style: GoogleFonts.cairo(
                                        color: isSelected ? Colors.white : Colors.white70,
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  city.region,
                                  style: GoogleFonts.cairo(color: Colors.white38, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRentalCard(BuildContext context, Map<String, dynamic> rental) {
    final carName = rental['ad_title']?.toString() ?? '${rental['make'] ?? ''} ${rental['model'] ?? ''}'.trim();
    final daily = rental['daily_price'] ?? rental['daily_rent_price'] ?? rental['price'] ?? 0;
    final city = rental['city']?.toString() ?? rental['neighborhood']?.toString() ?? 'طرابلس';
    final make = rental['make']?.toString() ?? '';
    final imagePath = AppHelpers.getFirstVehicleImage(rental);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RentalDetailsScreen(
              carData: Map<String, dynamic>.from(rental),
            ),
          ),
        );
      },
      child: Container(
        width: 165,
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight, width: 0.8),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: AppCachedImage(imageUrl: imagePath, fit: BoxFit.cover, width: 165, showWatermark: true),
            ),
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '📍 $city',
                        style: GoogleFonts.cairo(color: AppColors.accent, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                      if (make.isNotEmpty) BrandLogoWidget(brandName: make, size: 18),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    carName,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$daily د.ل / يوم',
                    style: const TextStyle(color: AppColors.accent, fontSize: 11.5, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.right,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSubmitOfferModal(BuildContext context, Map<String, dynamic> req) {
    final priceCtrl = TextEditingController();
    final yearCtrl = TextEditingController(text: '2023');
    final mileageCtrl = TextEditingController(text: '15,000 كم');
    final descCtrl = TextEditingController();
    bool isSubmitting = false;

    final make = req['make'] ?? '';
    final model = req['model'] ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetContext, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'تقديم عرض على $make $model',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white60),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const Divider(color: AppColors.borderLight),
                    const SizedBox(height: 12),

                    TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.cairo(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'السعر المعروض للسيارة (د.ل) *',
                        labelStyle: GoogleFonts.cairo(color: Colors.white70),
                        prefixIcon: const Icon(Icons.monetization_on_outlined, color: AppColors.accent),
                      ),
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: yearCtrl,
                            keyboardType: TextInputType.number,
                            style: GoogleFonts.cairo(color: Colors.white),
                            decoration: InputDecoration(
                              labelText: 'سنة الصنع',
                              labelStyle: GoogleFonts.cairo(color: Colors.white70),
                              prefixIcon: const Icon(Icons.calendar_today_outlined, color: Colors.white54, size: 18),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: mileageCtrl,
                            style: GoogleFonts.cairo(color: Colors.white),
                            decoration: InputDecoration(
                              labelText: 'الممشى (كم)',
                              labelStyle: GoogleFonts.cairo(color: Colors.white70),
                              prefixIcon: const Icon(Icons.speed_rounded, color: Colors.white54, size: 18),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      style: GoogleFonts.cairo(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'مواصفات وحالة السيارة المعروضة *',
                        labelStyle: GoogleFonts.cairo(color: Colors.white70),
                        hintText: 'اذكر تفاصيل السيارة، الصبغ، الفحص الفني، والمميزات...',
                        hintStyle: GoogleFonts.cairo(color: Colors.white38, fontSize: 12),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final ok = await AppHelpers.requireAuth(context, actionName: 'تقديم عرض سعر');
                                if (!ok || !sheetContext.mounted) return;
                                final price = double.tryParse(priceCtrl.text.trim());
                                if (price == null || descCtrl.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                                    const SnackBar(
                                      content: Text('يرجى كتابة السعر والمواصفات بشكل صحيح'),
                                      backgroundColor: Colors.redAccent,
                                    ),
                                  );
                                  return;
                                }

                                setModalState(() => isSubmitting = true);

                                final reqId = req['id'] ?? 1;
                                try {
                                  await ApiClient.post('/car-requests/$reqId/offers', data: {
                                    'price': price,
                                    'year': int.tryParse(yearCtrl.text) ?? 2023,
                                    'mileage': mileageCtrl.text,
                                    'description': descCtrl.text.trim(),
                                  });

                                  if (mounted) {
                                    if (sheetContext.mounted) {
                                      Navigator.pop(sheetContext);
                                    }
                                    if (context.mounted) {
                                      SuccessFeedbackDialog.show(
                                        context: context,
                                        title: 'تم تقديم عرضك بنجاح',
                                        message: 'تم إرسال عرضك ومواصفات السيارة بنجاح إلى المشتري، وسيتم إشعاره للتواصل والشات معك.',
                                        onConfirm: () => _fetchCarRequests(),
                                      );
                                    }
                                  }
                                } catch (e) {
                                  setModalState(() => isSubmitting = false);
                                  if (sheetContext.mounted) {
                                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                                      SnackBar(
                                        content: Text(AppHelpers.extractErrorMessage(e, 'يجب تسجيل الدخول أولاً لتقديم عرض')),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
                        child: isSubmitting
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Text(
                                'تأكيد وإرسال العرض للمشتري',
                                style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRequestedCarsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.accent.withOpacity(0.3), width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.flash_on_rounded, size: 14, color: AppColors.accent),
                    const SizedBox(width: 4),
                    Text(
                      'طلبات شراء نشطة',
                      style: GoogleFonts.cairo(color: AppColors.accent, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Text(
                'السيارات المطلوبة',
                style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Builder(
          builder: (context) {
            final displayedRequests = _selectedBrand == null
                ? _carRequests
                : _carRequests.where((r) {
                    final make = (r['make'] ?? '').toString().toLowerCase();
                    final sel = _selectedBrand!.toLowerCase();
                    return make.contains(sel) || sel.contains(make);
                  }).toList();

            return SizedBox(
              height: 225,
              child: _isLoadingRequests
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  : displayedRequests.isEmpty
                      ? Center(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                BrandLogoWidget(brandName: _selectedBrand ?? '', size: 36),
                                const SizedBox(height: 8),
                                Text(
                                  'لا توجد طلبات شراء حالية لسيارات ${_selectedBrand ?? ""}',
                                  style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          itemCount: displayedRequests.length,
                          separatorBuilder: (ctx, i) => const SizedBox(width: 14),
                          itemBuilder: (ctx, index) {
                            final req = displayedRequests[index];
                            final make = req['make'] ?? '';
                            final model = req['model'] ?? '';
                            final budget = req['budget'] != null ? req['budget'].toString() : 'حسب الاتفاق';
                            final city = req['city'] ?? 'طرابلس';
                            final isNearby = city == LocationService.currentCityNotifier.value;
                            final yMin = req['year_min']?.toString() ?? '2020';
                            final yMax = req['year_max']?.toString() ?? '2024';
                            final offersCount = req['offers_count'] ?? 0;
                            final notes = req['notes'] ?? '';

                            return Container(
                              width: 290,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isNearby ? AppColors.accent.withOpacity(0.5) : AppColors.borderLight,
                                  width: isNearby ? 1.4 : 1.0,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Colors.orange.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'مطلوب للشراء',
                                          style: GoogleFonts.cairo(color: Colors.orangeAccent, fontSize: 10.5, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Icon(
                                            isNearby ? Icons.my_location_rounded : Icons.location_on_outlined,
                                            size: 13,
                                            color: isNearby ? AppColors.accent : Colors.white54,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            isNearby ? '$city (موقعك)' : city,
                                            style: GoogleFonts.cairo(
                                              color: isNearby ? AppColors.accent : Colors.white60,
                                              fontSize: 11,
                                              fontWeight: isNearby ? FontWeight.bold : FontWeight.normal,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),

                          Text(
                            '$make $model',
                            style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),

                          Row(
                            children: [
                              Text(
                                'الميزانية: ',
                                style: GoogleFonts.cairo(color: Colors.white54, fontSize: 12),
                              ),
                              Text(
                                '$budget د.ل',
                                style: GoogleFonts.cairo(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 13.5),
                              ),
                              const Spacer(),
                              Text(
                                'موديل: $yMin - $yMax',
                                style: GoogleFonts.cairo(color: Colors.white60, fontSize: 11),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),

                          Expanded(
                            child: Text(
                              notes.isNotEmpty ? notes : 'مطلوب سيارة بحالة ممتازة وخالية من الصدم للمعاينة الفورية.',
                              style: GoogleFonts.cairo(color: Colors.white54, fontSize: 11, height: 1.3),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 10),

                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: ElevatedButton.icon(
                                  onPressed: () => _showSubmitOfferModal(context, req),
                                  icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 15),
                                  label: Text(
                                    'أضف عرضاً',
                                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.accent,
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 3,
                                child: OutlinedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (ctx) => RequestOffersScreen(requestData: req),
                                      ),
                                    );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: AppColors.borderLight, width: 1),
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  child: Text(
                                    'العروض ($offersCount)',
                                    style: GoogleFonts.cairo(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
            );
          },
        ),
      ],
    );
  }
}
