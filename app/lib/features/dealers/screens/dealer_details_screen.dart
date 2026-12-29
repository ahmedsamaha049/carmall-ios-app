import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../ads/screens/ad_details_screen.dart';
import '../../chat/screens/chat_screen.dart';

class DealerDetailsScreen extends StatefulWidget {
  final dynamic showroomId;
  final String dealerName;
  final String dealerLogo;

  const DealerDetailsScreen({
    super.key,
    this.showroomId,
    required this.dealerName,
    required this.dealerLogo,
  });

  @override
  State<DealerDetailsScreen> createState() => _DealerDetailsScreenState();
}

class _DealerDetailsScreenState extends State<DealerDetailsScreen> {
  Map<String, dynamic>? _showroom;
  List<dynamic> _vehicles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchShowroomDetails();
  }

  Future<void> _fetchShowroomDetails() async {
    if (widget.showroomId == null) {
      setState(() => _isLoading = false);
      return;
    }
    try {
      final res = await ApiClient.get('/showrooms/${widget.showroomId}');
      if (res.statusCode == 200 && res.data['data'] != null && mounted) {
        final data = Map<String, dynamic>.from(res.data['data']);
        setState(() {
          _showroom = data;
          _vehicles = List<dynamic>.from(data['vehicles'] ?? []);
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final name = _showroom?['name']?.toString() ?? widget.dealerName;
    final logo = AppHelpers.resolveMediaUrl(_showroom?['logo_url'] ?? _showroom?['logo'] ?? widget.dealerLogo);
    final owner = _showroom?['owner'] is Map ? Map<String, dynamic>.from(_showroom!['owner']) : null;
    final phone = owner?['phone']?.toString() ?? '';
    final description = _showroom?['description']?.toString() ?? 'معرض سيارات معتمد على منصة CarMall';

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: AppColors.surfaceDark,
            expandedHeight: 240.0,
            pinned: true,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: const Icon(Icons.share_rounded, color: Colors.white),
                tooltip: 'مشاركة رابط المعرض',
                onPressed: () {
                  final id = _showroom?['id'] ?? widget.showroomId;
                  AppHelpers.shareContent(
                    name,
                    '$description\nhttps://carmall.online/s/$id',
                  );
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [AppColors.accent.withOpacity(0.25), AppColors.backgroundDark],
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 36),
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surfaceDark,
                          border: Border.all(color: AppColors.accent, width: 2),
                        ),
                        child: ClipOval(
                          child: logo.isNotEmpty
                              ? AppCachedImage(imageUrl: logo, width: 96, height: 96, fit: BoxFit.cover)
                              : const Icon(Icons.storefront_rounded, color: AppColors.accent, size: 44),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        name,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          description,
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => AppHelpers.callPhone(context, phone),
                          icon: const Icon(Icons.call, color: Colors.white, size: 20),
                          label: const Text('اتصال', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final ok = await AppHelpers.requireAuth(context, actionName: 'مراسلة المعرض');
                            if (!ok || !context.mounted) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ChatScreen(
                                  sellerName: name,
                                  sellerId: owner?['id'],
                                  sellerPhone: phone,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.chat, color: Colors.white, size: 20),
                          label: const Text('مراسلة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2A3441),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'السيارات المتاحة',
                    style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
          if (_isLoading)
            const SliverToBoxAdapter(
              child: Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: AppColors.accent))),
            )
          else if (_vehicles.isEmpty)
            const SliverToBoxAdapter(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('لا توجد مركبات منشورة حالياً في هذا المعرض', style: TextStyle(color: Colors.white54)),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.75,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final v = Map<String, dynamic>.from(_vehicles[index]);
                    return _buildCarCard(context, v);
                  },
                  childCount: _vehicles.length,
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _buildCarCard(BuildContext context, Map<String, dynamic> vehicle) {
    final carName = vehicle['ad_title']?.toString() ?? '${vehicle['make'] ?? ''} ${vehicle['model'] ?? ''}'.trim();
    final price = vehicle['price'] ?? 0;
    final imgUrl = AppHelpers.getFirstVehicleImage(vehicle);

    return GestureDetector(
      onTap: () {
        if (vehicle['id'] != null) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AdDetailsScreen(vehicleId: vehicle['id'])),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: AppCachedImage(imageUrl: imgUrl, fit: BoxFit.cover, width: double.infinity),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    carName,
                    style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$price د.ل',
                    style: const TextStyle(color: AppColors.accent, fontSize: 13.5, fontWeight: FontWeight.bold),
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
