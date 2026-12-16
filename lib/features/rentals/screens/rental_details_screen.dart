import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/widgets/car_specifications_widget.dart';
import '../../../core/widgets/success_feedback_dialog.dart';

class RentalDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> carData;

  const RentalDetailsScreen({super.key, required this.carData});

  @override
  State<RentalDetailsScreen> createState() => _RentalDetailsScreenState();
}

class _RentalDetailsScreenState extends State<RentalDetailsScreen> {
  // Dynamic vehicle specifications
  late Map<String, dynamic> _vehicleSpecs;
  late String _title;
  late String _priceText;
  late double _dailyPrice;
  late String _imageUrl;
  List<String> _images = [];
  int _currentImage = 0;

  @override
  void initState() {
    super.initState();
    _applyRentalData(widget.carData);
    _fetchFreshRentalDetails();
  }

  void _applyRentalData(Map<String, dynamic> car) {
    final vehicleObj = (car['vehicle'] is Map) ? Map<String, dynamic>.from(car['vehicle']) : car;
    _title = (car['ad_title'] ?? car['name'] ?? '${vehicleObj['make'] ?? ''} ${vehicleObj['model'] ?? ''}').toString();
    _dailyPrice = double.tryParse((car['daily_price'] ?? car['daily_rent_price'] ?? 250).toString()) ?? 250.0;
    _priceText = '${_dailyPrice.toStringAsFixed(0)} د.ل/يوم';
    _images = AppHelpers.getVehicleImages(vehicleObj);
    _imageUrl = _images.isNotEmpty ? _images.first : '';

    _vehicleSpecs = {
      'make': vehicleObj['make'] ?? (car['brand'] ?? '—'),
      'model': vehicleObj['model'] ?? '',
      'year': vehicleObj['year'] ?? '',
      'condition': vehicleObj['condition'] ?? '—',
      'body_type': vehicleObj['body_type'] ?? '—',
      'exterior_color': vehicleObj['exterior_color'] ?? '—',
      'interior_color': vehicleObj['interior_color'] ?? '—',
      'engine_capacity': vehicleObj['engine_capacity'] ?? '—',
      'mileage': vehicleObj['mileage']?.toString() ?? '0',
      'fuel_type': vehicleObj['fuel_type'] ?? '—',
      'transmission': vehicleObj['transmission'] ?? '—',
      'license_status': vehicleObj['license_status'] ?? 'تأمين شامل ساري',
      'technical_features': vehicleObj['technical_features'] ?? [],
      'external_features': vehicleObj['external_features'] ?? [],
      'internal_features': vehicleObj['internal_features'] ?? [],
    };
  }

  Future<void> _fetchFreshRentalDetails() async {
    final id = widget.carData['id'];
    if (id == null) return;
    try {
      final res = await ApiClient.get('/rentals/$id');
      if (res.statusCode == 200 && res.data['data'] is Map && mounted) {
        setState(() {
          _applyRentalData(Map<String, dynamic>.from(res.data['data'] as Map));
        });
      }
    } catch (_) {}
  }

  Future<void> _showBookingBottomSheet(BuildContext context) async {
    final ok = await AppHelpers.requireAuth(context, actionName: 'طلب استئجار هذه السيارة');
    if (!ok || !context.mounted) return;

    final now = DateTime.now();
    DateTime startDate = DateTime(now.year, now.month, now.day);
    DateTime endDate = startDate.add(const Duration(days: 2));
    bool isSubmitting = false;
    String? errorMessage;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final days = endDate.difference(startDate).inDays.clamp(1, 365);
            final total = days * _dailyPrice;
            return SafeArea(
              top: false,
              child: Container(
                padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
                decoration: const BoxDecoration(
                  color: Color(0xFF151921),
                  borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
                  border: Border(top: BorderSide(color: AppColors.borderLight)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const SizedBox(width: 36),
                          const Expanded(
                            child: Text(
                              'طلب استئجار',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            onPressed: isSubmitting ? null : () => Navigator.pop(sheetCtx),
                            icon: const Icon(Icons.close_rounded, color: Colors.white54),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
                                      final picked = await showDatePicker(
                                        context: sheetCtx,
                                        initialDate: startDate.isBefore(today) ? today : startDate,
                                        firstDate: today,
                                        lastDate: DateTime(2030),
                                      );
                                      if (picked != null) {
                                        setSheetState(() {
                                          startDate = picked;
                                          errorMessage = null;
                                          if (!endDate.isAfter(startDate)) {
                                            endDate = startDate.add(const Duration(days: 1));
                                          }
                                        });
                                      }
                                    },
                              icon: const Icon(Icons.calendar_today, size: 15, color: AppColors.accent),
                              label: Text(
                                'من: ${startDate.year}/${startDate.month}/${startDate.day}',
                                style: const TextStyle(color: Colors.white, fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: sheetCtx,
                                        initialDate: endDate.isBefore(startDate.add(const Duration(days: 1)))
                                            ? startDate.add(const Duration(days: 1))
                                            : endDate,
                                        firstDate: startDate.add(const Duration(days: 1)),
                                        lastDate: DateTime(2030),
                                      );
                                      if (picked != null) {
                                        setSheetState(() {
                                          endDate = picked;
                                          errorMessage = null;
                                        });
                                      }
                                    },
                              icon: const Icon(Icons.event, size: 15, color: AppColors.accent),
                              label: Text(
                                'إلى: ${endDate.year}/${endDate.month}/${endDate.day}',
                                style: const TextStyle(color: Colors.white, fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'المدة: $days أيام • الإجمالي التقديري: ${total.toStringAsFixed(0)} د.ل',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.amber, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      if (errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  errorMessage!,
                                  style: const TextStyle(color: Colors.redAccent, fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                setSheetState(() {
                                  isSubmitting = true;
                                  errorMessage = null;
                                });
                                try {
                                  final res = await ApiClient.post('/rentals/book', data: {
                                    'vehicle_id': widget.carData['id'],
                                    'start_date': startDate.toIso8601String().split('T').first,
                                    'end_date': endDate.toIso8601String().split('T').first,
                                  });
                                  if ((res.statusCode == 200 || res.statusCode == 201) && mounted) {
                                    Navigator.pop(sheetCtx);
                                    SuccessFeedbackDialog.show(
                                      context: context,
                                      title: 'تم تأكيد طلب الاستئجار بنجاح',
                                      message: 'تم إرسال طلبك إلى شركة التأجير، وسيقوم ممثل الخدمة بالتواصل معك لتسليم المركبة.',
                                    );
                                  } else {
                                    setSheetState(() {
                                      isSubmitting = false;
                                      errorMessage = AppHelpers.extractErrorMessage(res, 'تعذر إتمام الحجز، يرجى المحاولة مرة أخرى');
                                    });
                                  }
                                } catch (e) {
                                  setSheetState(() {
                                    isSubmitting = false;
                                    errorMessage = AppHelpers.extractErrorMessage(e, 'تعذر إتمام الحجز، تأكد من الاتصال وحالة التواريخ المختارة');
                                  });
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: isSubmitting
                            ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('تأكيد الحجز', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: CustomScrollView(
        slivers: [
          // Image AppBar
          SliverAppBar(
            expandedHeight: 300.0,
            pinned: true,
            backgroundColor: AppColors.backgroundDark,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  _images.isNotEmpty
                      ? PageView.builder(
                          itemCount: _images.length,
                          onPageChanged: (i) => setState(() => _currentImage = i),
                          itemBuilder: (_, idx) => AppCachedImage(
                            imageUrl: _images[idx],
                            fit: BoxFit.cover,
                            showWatermark: true,
                          ),
                        )
                      : AppCachedImage(
                          imageUrl: _imageUrl,
                          fit: BoxFit.cover,
                          showWatermark: true,
                        ),
                  IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            AppColors.backgroundDark.withOpacity(0.8),
                            AppColors.backgroundDark,
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_images.length > 1)
                    Positioned(
                      bottom: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                        child: Text('${_currentImage + 1} / ${_images.length}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title and Price
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          _title,
                          style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.accent),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _priceText,
                              style: const TextStyle(color: AppColors.accent, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Rental specific terms or prices
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E232E),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text('أسبوعي', style: TextStyle(color: Colors.white70, fontSize: 14)),
                            SizedBox(height: 4),
                            Text('خصم 10%', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Container(width: 1, height: 40, color: Colors.white24),
                        Column(
                          children: [
                            Text('شهري', style: TextStyle(color: Colors.white70, fontSize: 14)),
                            SizedBox(height: 4),
                            Text('خصم 25%', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Container(width: 1, height: 40, color: Colors.white24),
                        Column(
                          children: [
                            Text('التأمين', style: TextStyle(color: Colors.white70, fontSize: 14)),
                            SizedBox(height: 4),
                            Text('شامل', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // Reusable Specs Widget
                  CarSpecificationsWidget(vehicle: _vehicleSpecs),
                  
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: AppColors.backgroundDark,
            border: Border(top: BorderSide(color: Color(0xFF1E293B))),
          ),
          child: ElevatedButton(
            onPressed: () => _showBookingBottomSheet(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
              minimumSize: const Size(double.infinity, 54),
            ),
            child: const Text('طلب استئجار', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ),
    );
  }
}
