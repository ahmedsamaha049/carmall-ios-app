import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../ads/screens/add_ad_screen.dart';
import '../../ads/screens/ad_details_screen.dart';

class MyAdsScreen extends StatefulWidget {
  const MyAdsScreen({super.key});

  @override
  State<MyAdsScreen> createState() => _MyAdsScreenState();
}

class _MyAdsScreenState extends State<MyAdsScreen> {
  bool _isLoading = true;
  List<dynamic> _myAds = [];

  @override
  void initState() {
    super.initState();
    _fetchMyAds();
  }

  Future<void> _fetchMyAds() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiClient.get('/my-vehicles');
      if (res.statusCode == 200 && res.data['data'] != null && mounted) {
        setState(() {
          _myAds = res.data['data'] as List;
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
      setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmAndDeleteAd(Map<String, dynamic> ad) async {
    final title = (ad['ad_title'] ?? ad['title'] ?? '${ad['make'] ?? ''} ${ad['model'] ?? ''}').toString();
    final imageUrl = AppHelpers.getFirstVehicleImage(ad);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.borderLight),
        ),
        title: const Row(
          children: [
            Icon(Icons.delete_forever_rounded, color: Colors.redAccent, size: 26),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'تأكيد حذف الإعلان',
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (imageUrl.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AppCachedImage(imageUrl: imageUrl, height: 110, width: double.infinity, fit: BoxFit.cover),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'هل أنت متأكد من حذف إعلان «$title» نهائياً؟\nلا يمكن التراجع عن هذا الإجراء بعد التأكيد.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.55),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 18),
            label: const Text('نعم، احذف الإعلان', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _deleteAd(ad['id']);
    }
  }

  Future<void> _deleteAd(int id) async {
    try {
      final res = await ApiClient.delete('/vehicles/$id');
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _myAds.removeWhere((ad) => ad['id'] == id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف الإعلان بنجاح'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: const Text('إعلاناتي المعروضة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.accent),
            tooltip: 'إضافة إعلان جديد',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddAdScreen()),
              );
              _fetchMyAds();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const VerticalListShimmer(count: 5, itemHeight: 108)
          : _myAds.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.directions_car_outlined, color: Colors.white24, size: 64),
                      const SizedBox(height: 16),
                      const Text('لا توجد إعلانات منشورة حالياً', style: TextStyle(color: Colors.white60, fontSize: 16)),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const AddAdScreen()),
                          );
                          _fetchMyAds();
                        },
                        icon: const Icon(Icons.add_rounded, color: Colors.white),
                        label: const Text('أضف إعلانك الأول الآن', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  color: AppColors.accent,
                  onRefresh: _fetchMyAds,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _myAds.length,
                    itemBuilder: (context, index) {
                      final ad = _myAds[index] as Map<String, dynamic>;
                      final statusStr = (ad['status'] ?? 'available').toString();
                      final isSold = statusStr == 'sold' || statusStr == 'تم البيع';
                      final isPending = statusStr == 'pending';
                      final isRejected = statusStr == 'rejected';
                      final String statusLabel = isSold
                          ? 'تم البيع'
                          : (isPending ? '⏳ قيد المراجعة' : (isRejected ? '❌ مرفوض' : '✅ معتمد ونشط'));
                      final Color statusBadgeColor = isSold
                          ? Colors.white54
                          : (isPending ? Colors.orangeAccent : (isRejected ? Colors.redAccent : Colors.greenAccent));
                      final title = (ad['ad_title'] ?? ad['title'] ?? '${ad['make'] ?? ''} ${ad['model'] ?? ''}').toString();
                      final priceVal = ad['sale_price'] ?? ad['daily_rent_price'] ?? ad['price'] ?? 0;
                      final priceText = '$priceVal ${SettingsService.currencySymbol(ad['currency']?.toString())}';
                      final views = ad['views_count'] ?? ad['views'] ?? 0;
                      final createdAt = (ad['created_at'] ?? '').toString().split('T').first;
                      final imageUrl = AppHelpers.getFirstVehicleImage(ad);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSold ? Colors.white10 : AppColors.borderLight,
                            width: 1.0,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AdDetailsScreen(vehicleId: ad['id']),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: AppCachedImage(
                                    imageUrl: imageUrl,
                                    width: 84,
                                    height: 84,
                                    fit: BoxFit.cover,
                                    showWatermark: true,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              title,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13.5,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: statusBadgeColor.withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              statusLabel,
                                              style: TextStyle(
                                                color: statusBadgeColor,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        priceText,
                                        style: const TextStyle(
                                          color: AppColors.accent,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(Icons.remove_red_eye_outlined, color: Colors.white38, size: 14),
                                          const SizedBox(width: 4),
                                          Text('$views مشاهدة', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                                          const Spacer(),
                                          Text(createdAt, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                                  tooltip: 'حذف الإعلان',
                                  onPressed: () => _confirmAndDeleteAd(ad),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
