import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/widgets/app_shimmer.dart';

class MyRentalsScreen extends StatefulWidget {
  const MyRentalsScreen({super.key});

  @override
  State<MyRentalsScreen> createState() => _MyRentalsScreenState();
}

class _MyRentalsScreenState extends State<MyRentalsScreen> {
  bool _isLoading = true;
  List<dynamic> _bookings = [];

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    try {
      final res = await ApiClient.get('/my-rentals');
      if (res.statusCode == 200 && res.data['data'] is List && mounted) {
        setState(() {
          _bookings = List<dynamic>.from(res.data['data']);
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
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text('حجوزات الإيجار الخاصة بي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: _fetchBookings,
        child: _isLoading
            ? ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: 4,
                itemBuilder: (_, __) => const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: ShimmerBox(width: double.infinity, height: 112, radius: 16),
                ),
              )
            : _bookings.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 120),
                      Center(
                        child: Column(
                          children: [
                            Icon(Icons.car_rental_rounded, color: Colors.white24, size: 60),
                            SizedBox(height: 14),
                            Text('لا توجد حجوزات إيجار مسجلة بعد', style: TextStyle(color: Colors.white54, fontSize: 15)),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _bookings.length,
                    itemBuilder: (context, index) {
                      final b = Map<String, dynamic>.from(_bookings[index]);
                      final v = (b['vehicle'] is Map) ? Map<String, dynamic>.from(b['vehicle']) : <String, dynamic>{};
                      final status = (b['status'] ?? 'pending').toString();
                      final title = v['ad_title']?.toString() ?? '${v['make'] ?? ''} ${v['model'] ?? ''}'.trim();
                      final total = b['total_price'] ?? 0;
                      final startDate = (b['start_date'] ?? '').toString().split('T').first;
                      final endDate = (b['end_date'] ?? '').toString().split('T').first;

                      Color sColor = Colors.amber;
                      String sText = '⏳ قيد مراجعة التأكيد';
                      if (status == 'active') {
                        sColor = Colors.greenAccent;
                        sText = '✅ مؤكد ونشط';
                      } else if (status == 'completed') {
                        sColor = Colors.lightBlueAccent;
                        sText = '🏁 مكتمل';
                      } else if (status == 'cancelled') {
                        sColor = Colors.redAccent;
                        sText = '❌ ملغي';
                      }

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: sColor.withOpacity(0.35)),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: AppCachedImage(
                                imageUrl: AppHelpers.getFirstVehicleImage(v),
                                width: 82,
                                height: 82,
                                fit: BoxFit.cover,
                                showWatermark: true,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title.isNotEmpty ? title : 'سيارة إيجار',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'من $startDate إلى $endDate',
                                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: sColor.withOpacity(0.16),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: sColor.withOpacity(0.6)),
                                        ),
                                        child: Text(sText, style: TextStyle(color: sColor, fontSize: 10.5, fontWeight: FontWeight.bold)),
                                      ),
                                      Text(
                                        '$total د.ل',
                                        style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 13.5),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
