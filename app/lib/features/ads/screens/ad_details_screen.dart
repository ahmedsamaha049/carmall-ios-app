import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/favorites_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/widgets/car_specifications_widget.dart';
import '../../chat/screens/chat_screen.dart';

class AdDetailsScreen extends StatefulWidget {
  final int vehicleId;
  final Map<String, dynamic>? vehicleData;

  const AdDetailsScreen({super.key, required this.vehicleId, this.vehicleData});

  @override
  State<AdDetailsScreen> createState() => _AdDetailsScreenState();
}

class _AdDetailsScreenState extends State<AdDetailsScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _vehicle;
  bool _isScrolled = false;
  int _currentImage = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.vehicleData != null) {
      _vehicle = widget.vehicleData;
      _isLoading = false;
    }
    _scrollController.addListener(() {
      if (_scrollController.offset > 200 && !_isScrolled) {
        setState(() => _isScrolled = true);
      } else if (_scrollController.offset <= 200 && _isScrolled) {
        setState(() => _isScrolled = false);
      }
    });
    _fetchVehicleDetails();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchVehicleDetails() async {
    try {
      final response = await ApiClient.get('/vehicles/${widget.vehicleId}');
      if (response.statusCode == 200 && mounted) {
        final raw = response.data is Map && response.data['vehicle'] != null
            ? response.data['vehicle']
            : response.data;
        setState(() {
          _vehicle = Map<String, dynamic>.from(raw);
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  String _formatDate(dynamic iso) {
    if (iso == null) return 'حديثاً';
    try {
      final dt = DateTime.parse(iso.toString());
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
      return 'منذ ${diff.inDays} يوم';
    } catch (_) {
      return 'حديثاً';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundDark,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    if (_vehicle == null) {
      return Scaffold(
        backgroundColor: AppColors.backgroundDark,
        appBar: AppBar(backgroundColor: Colors.transparent, iconTheme: const IconThemeData(color: Colors.white)),
        body: const Center(child: Text('المركبة غير موجودة', style: TextStyle(color: Colors.white))),
      );
    }

    final images = AppHelpers.getVehicleImages(_vehicle!);
    final title = _vehicle!['ad_title']?.toString() ?? '${_vehicle!['make'] ?? ''} ${_vehicle!['model'] ?? ''} ${_vehicle!['year'] ?? ''}'.trim();
    final city = _vehicle!['city']?.toString() ?? _vehicle!['neighborhood']?.toString() ?? 'ليبيا';
    final sellerUser = _vehicle!['user'] is Map ? Map<String, dynamic>.from(_vehicle!['user']) : null;
    final advInfo = _vehicle!['advertiser_info'] is Map ? Map<String, dynamic>.from(_vehicle!['advertiser_info']) : {};
    final sellerName = sellerUser?['name']?.toString() ?? advInfo['name']?.toString() ?? 'المعلن';
    final sellerPhone = sellerUser?['phone']?.toString() ?? advInfo['phone']?.toString() ?? '';
    final sellerAvatar = AppHelpers.resolveMediaUrl(sellerUser?['avatar']);

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverAppBar(
                expandedHeight: 300.0,
                pinned: true,
                backgroundColor: AppColors.backgroundDark,
                iconTheme: const IconThemeData(color: Colors.white),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.flag_outlined, color: Colors.white70),
                    tooltip: 'الإبلاغ عن الإعلان',
                    onPressed: () => AppHelpers.showReportDialog(
                      context,
                      vehicleId: widget.vehicleId,
                      reportedUserId: _vehicle!['user_id'] is int ? _vehicle!['user_id'] : null,
                      targetLabel: 'هذا الإعلان',
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.share_rounded, color: Colors.white),
                    tooltip: 'مشاركة الإعلان',
                    onPressed: () => AppHelpers.shareContent(title, 'السعر: ${_vehicle!['price']} د.ل • الموقع: $city'),
                  ),
                  ValueListenableBuilder<List<Map<String, dynamic>>>(
                    valueListenable: FavoritesService.favoritesNotifier,
                    builder: (context, _, __) {
                      final isFav = FavoritesService.isFavorite(widget.vehicleId);
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: const BoxDecoration(color: Colors.black38, shape: BoxShape.circle),
                        child: IconButton(
                          icon: Icon(
                            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            color: isFav ? Colors.redAccent : Colors.white,
                            size: 22,
                          ),
                          onPressed: () async {
                            final ok = await AppHelpers.requireAuth(context, actionName: 'حفظ السيارة في المفضلة');
                            if (!ok || !context.mounted) return;
                            final added = await FavoritesService.toggleFavorite(_vehicle!);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(added ? 'تم حفظ السيارة في المفضلة' : 'تمت الإزالة من المفضلة'),
                                  backgroundColor: added ? Colors.green.shade800 : Colors.black87,
                                ),
                              );
                            }
                          },
                        ),
                      );
                    },
                  ),
                ],
                title: AnimatedOpacity(
                  opacity: _isScrolled ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      images.isNotEmpty
                          ? PageView.builder(
                              itemCount: images.length,
                              onPageChanged: (i) => setState(() => _currentImage = i),
                              itemBuilder: (_, idx) => AppCachedImage(
                                imageUrl: images[idx],
                                fit: BoxFit.cover,
                                showWatermark: true,
                              ),
                            )
                          : const Icon(Icons.directions_car, size: 100, color: Colors.white24),
                      IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                AppColors.backgroundDark.withOpacity(0.75),
                                AppColors.backgroundDark,
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (images.length > 1)
                        Positioned(
                          bottom: 20,
                          left: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                            child: Text('${_currentImage + 1} / ${images.length}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                          ),
                        ),
                      Positioned(
                        bottom: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(12)),
                          child: Text(
                            '${_vehicle!['price']} د.ل',
                            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                          ),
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
                      Text(title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                      if (_vehicle!['status'] == 'rejected' &&
                          _vehicle!['rejection_reason'] != null &&
                          _vehicle!['rejection_reason'].toString().trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                          ),
                          child: Text(
                            'سبب الرفض من الإدارة: ${_vehicle!['rejection_reason']}',
                            style: const TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                      if (advInfo['price_option'] != null && advInfo['price_option'].toString().trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.accent.withOpacity(0.4)),
                          ),
                          child: Text(
                            advInfo['price_option'].toString(),
                            style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.access_time, color: Colors.white54, size: 16),
                          const SizedBox(width: 4),
                          Text(_formatDate(_vehicle!['created_at']), style: const TextStyle(color: Colors.white54, fontSize: 13)),
                          const SizedBox(width: 16),
                          const Icon(Icons.location_on, color: Colors.white54, size: 16),
                          const SizedBox(width: 4),
                          Text(city, style: const TextStyle(color: Colors.white54, fontSize: 13)),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // بطاقة المعلن بصورته الشخصية الحقيقية
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: AppColors.surfaceLight,
                              child: sellerAvatar.isNotEmpty
                                  ? ClipOval(child: AppCachedImage(imageUrl: sellerAvatar, width: 44, height: 44, fit: BoxFit.cover))
                                  : const Icon(Icons.person, color: AppColors.accent),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(sellerName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                                  if (sellerPhone.isNotEmpty)
                                    Text(sellerPhone, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                                ],
                              ),
                            ),
                            if (sellerPhone.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.call, color: Colors.greenAccent),
                                onPressed: () => AppHelpers.callPhone(context, sellerPhone),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      CarSpecificationsWidget(vehicle: _vehicle!),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.backgroundDark,
                border: Border(top: BorderSide(color: Color(0xFF1E293B))),
              ),
              child: Row(
                children: [
                  if (sellerPhone.isNotEmpty) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => AppHelpers.callPhone(context, sellerPhone),
                        icon: const Icon(Icons.phone, color: Colors.greenAccent),
                        label: const Text('اتصال', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.greenAccent),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final ok = await AppHelpers.requireAuth(context, actionName: 'التواصل مع البائع');
                        if (!ok || !context.mounted) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChatScreen(
                              sellerName: sellerName,
                              sellerId: _vehicle!['user_id'] ?? sellerUser?['id'],
                              vehicleId: widget.vehicleId,
                              sellerPhone: sellerPhone,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
                      label: const Text('تواصل مع البائع', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
