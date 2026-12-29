import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/brand_logo_widget.dart';
import '../../../core/widgets/main_scaffold.dart';
import 'rental_details_screen.dart';
import 'add_rental_screen.dart';

class RentalsScreen extends StatefulWidget {
  const RentalsScreen({super.key});

  @override
  State<RentalsScreen> createState() => _RentalsScreenState();
}

class _RentalsScreenState extends State<RentalsScreen> {
  int _selectedCarIndex = 0;
  DateTime? _pickupDate;
  DateTime? _returnDate;
  bool _isLoading = true;
  bool _isBooking = false;
  List<dynamic> _rentalCars = [];

  void _onTabChanged() {
    if (MainScaffold.activeTabNotifier.value == 2 && mounted) {
      _fetchRentalCars();
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchRentalCars();
    MainScaffold.activeTabNotifier.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    MainScaffold.activeTabNotifier.removeListener(_onTabChanged);
    super.dispose();
  }

  Future<void> _fetchRentalCars() async {
    try {
      final params = <String, dynamic>{};
      if (_pickupDate != null && _returnDate != null) {
        params['start_date'] = _pickupDate!.toIso8601String().split('T').first;
        params['end_date'] = _returnDate!.toIso8601String().split('T').first;
      }
      final response = await ApiClient.get('/rentals', queryParameters: params);
      if (response.statusCode == 200 && response.data['data'] != null && mounted) {
        setState(() {
          _rentalCars = response.data['data'];
          _isLoading = false;
        });
        return;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
        );
      }
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _selectDates(BuildContext context) async {
    final DateTime? pickedStart = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.accent,
              onPrimary: Colors.white,
              surface: Color(0xFF1E232E),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedStart != null && mounted) {
      final DateTime? pickedEnd = await showDatePicker(
        context: context,
        initialDate: pickedStart.add(const Duration(days: 1)),
        firstDate: pickedStart,
        lastDate: DateTime(2030),
        builder: (context, child) {
          return Theme(
            data: ThemeData.dark().copyWith(
              colorScheme: const ColorScheme.dark(
                primary: AppColors.accent,
                onPrimary: Colors.white,
                surface: Color(0xFF1E232E),
                onSurface: Colors.white,
              ),
            ),
            child: child!,
          );
        },
      );

      if (pickedEnd != null) {
        setState(() {
          _pickupDate = pickedStart;
          _returnDate = pickedEnd;
          _isLoading = true;
        });
        _fetchRentalCars();
      }
    }
  }

  void _showBookingSuccess() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF151921),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Icon(Icons.check_circle, color: Colors.greenAccent, size: 60),
          content: const Text(
            'تم تسجيل طلب الحجز بنجاح!\nسنتواصل معك قريباً لتأكيد الموعد.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          actions: [
            Center(
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                child: const Text('حسناً', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    String dateRangeText = 'تاريخ الاستلام - تاريخ التسليم';
    if (_pickupDate != null && _returnDate != null) {
      dateRangeText = '${_pickupDate!.year}/${_pickupDate!.month}/${_pickupDate!.day} - ${_returnDate!.year}/${_returnDate!.month}/${_returnDate!.day}';
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('سيارات الإيجار', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        centerTitle: true,
        actions: [
          // زر إضافة سيارة للإيجار المطلوب
          IconButton(
            tooltip: 'إضافة سيارة للإيجار',
            icon: const Icon(Icons.add_circle, color: AppColors.accent, size: 28),
            onPressed: () async {
              final ok = await AppHelpers.requireAuth(context, actionName: 'إضافة سيارة للإيجار');
              if (!ok || !context.mounted) return;
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddRentalScreen()),
              );
              _fetchRentalCars();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.accent,
          onRefresh: _fetchRentalCars,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),

                // Date Picker Input
                GestureDetector(
                  onTap: () => _selectDates(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E232E),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _pickupDate != null ? AppColors.accent : Colors.white12,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_month, color: _pickupDate != null ? AppColors.accent : Colors.white54),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            dateRangeText,
                            style: TextStyle(
                              color: _pickupDate != null ? Colors.white : Colors.white54,
                              fontSize: 15,
                              fontWeight: _pickupDate != null ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down, color: Colors.white54),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'الأسطول المتاح للإيجار',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    Text(
                      '${_rentalCars.length} سيارة متاحة',
                      style: const TextStyle(fontSize: 13, color: AppColors.accent),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                if (_isLoading)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.78,
                    ),
                    itemCount: 4,
                    itemBuilder: (_, __) => const ShimmerBox(width: double.infinity, height: 180, radius: 16),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.78,
                    ),
                    itemCount: _rentalCars.length,
                    itemBuilder: (context, index) {
                      final item = _rentalCars[index];
                      final name = item['ad_title'] ?? item['name'] ?? '${item['make']} ${item['model']}';
                      final price = item['daily_price'] != null
                          ? '${item['daily_price']} د.ل/يوم'
                          : (item['price']?.toString() ?? '250 د.ل/يوم');
                      final brand = item['make'] ?? item['brand'] ?? 'فورد';
                      final brandLogo = item['brand_logo'];
                      final isSelected = _selectedCarIndex == index;

                      return GestureDetector(
                        onTap: () {
                          setState(() => _selectedCarIndex = index);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => RentalDetailsScreen(
                                carData: Map<String, dynamic>.from(item),
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E232E),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected ? AppColors.accent : Colors.white12,
                              width: isSelected ? 2.0 : 1.0,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  BrandLogoWidget(brandName: brand, logoUrl: brandLogo, size: 28),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text('متاح', style: TextStyle(color: Colors.greenAccent, fontSize: 10)),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Center(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: AppCachedImage(
                                    imageUrl: AppHelpers.getFirstVehicleImage(item),
                                    height: 70,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    showWatermark: true,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                price,
                                style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                const SizedBox(height: 32),

                // Book Now Button
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isBooking
                        ? null
                        : () async {
                            final ok = await AppHelpers.requireAuth(context, actionName: 'حجز سيارة للإيجار');
                            if (!ok || !context.mounted) return;
                            if (_rentalCars.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('لا توجد سيارات متاحة للحجز حالياً')),
                              );
                              return;
                            }
                            if (_pickupDate == null || _returnDate == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('الرجاء اختيار تاريخ الاستلام والتسليم أولاً'),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                              return;
                            }
                            final selectedCar = _rentalCars[_selectedCarIndex.clamp(0, _rentalCars.length - 1)];
                            setState(() => _isBooking = true);
                            try {
                              final res = await ApiClient.post('/rentals/book', data: {
                                'vehicle_id': selectedCar['id'],
                                'start_date': _pickupDate!.toIso8601String().split('T').first,
                                'end_date': _returnDate!.toIso8601String().split('T').first,
                              });
                              if ((res.statusCode == 200 || res.statusCode == 201) && mounted) {
                                _showBookingSuccess();
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(AppHelpers.extractErrorMessage(e)),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _isBooking = false);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: _isBooking
                        ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text(
                            'احجز الآن بالبيانات المختارة',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                  ),
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
