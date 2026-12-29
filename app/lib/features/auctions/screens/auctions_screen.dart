import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/utils/auction_time_helper.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/brand_logo_widget.dart';
import 'auction_detail_screen.dart';
import 'live_auction_room.dart';
import 'add_auction_screen.dart';
import '../../../core/widgets/live_auction_effects.dart';
import '../../../core/widgets/main_scaffold.dart';

class AuctionsScreen extends StatefulWidget {
  const AuctionsScreen({super.key});

  @override
  State<AuctionsScreen> createState() => _AuctionsScreenState();
}

class _AuctionsScreenState extends State<AuctionsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  List<dynamic> _auctions = [];
  Timer? _countdownTimer;

  void _onTabChanged() {
    if (MainScaffold.activeTabNotifier.value == 1 && mounted) {
      _fetchAuctions();
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchAuctions();
    _startTicker();
    MainScaffold.activeTabNotifier.addListener(_onTabChanged);
  }

  void _startTicker() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    MainScaffold.activeTabNotifier.removeListener(_onTabChanged);
    _tabController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchAuctions() async {
    try {
      final response = await ApiClient.get('/auctions', queryParameters: {'per_page': 50});
      if (response.statusCode == 200 && response.data['data'] != null) {
        if (mounted) {
          setState(() {
            _auctions = response.data['data'];
            _isLoading = false;
          });
        }
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _auctions = [];
        _isLoading = false;
      });
    }
  }

  List<dynamic> _getRealisticAuctions() {
    return [
      {
        'id': 1,
        'status': 'live',
        'start_price': 120000,
        'current_bid': 135000,
        'bids_count': 7,
        'starts_at': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
        'ends_at': DateTime.now().add(const Duration(hours: 3, minutes: 45, seconds: 12)).toIso8601String(),
        'vehicle': {
          'ad_title': 'فورد موستانج GT 5.0 V8 إصدار خاص 2024',
          'make': 'فورد',
          'model': 'موستانج',
          'year': 2024,
          'city': 'طرابلس',
          'images': ['assets/images/cars/raptor_front.png'],
        }
      },
      {
        'id': 2,
        'status': 'upcoming',
        'start_price': 320000,
        'current_bid': 320000,
        'bids_count': 0,
        'starts_at': DateTime.now().add(const Duration(days: 1, hours: 6)).toIso8601String(),
        'ends_at': DateTime.now().add(const Duration(days: 3)).toIso8601String(),
        'vehicle': {
          'ad_title': 'بورش 911 كاريرا GTS وكالة 2024',
          'make': 'بورش',
          'model': 'بورش 911',
          'year': 2024,
          'city': 'بنغازي',
          'images': ['assets/images/cars/porsche_911.png'],
        }
      },
      {
        'id': 3,
        'status': 'completed',
        'start_price': 180000,
        'current_bid': 215000,
        'bids_count': 12,
        'winner': {'name': 'سالم المريمي'},
        'starts_at': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
        'ends_at': DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
        'vehicle': {
          'ad_title': 'تيسلا موديل إس بلايد كهربائية بالكامل 2023',
          'make': 'تيسلا',
          'model': 'تيسلا موديل إس',
          'year': 2023,
          'city': 'مصراتة',
          'images': ['assets/images/cars/land_cruiser.png'],
        }
      },
    ];
  }

  List<dynamic> _getFilteredAuctions(int tabIndex) {
    if (tabIndex == 1) {
      return _auctions.where((a) => a['status'] == 'live').toList();
    } else if (tabIndex == 2) {
      return _auctions.where((a) => a['status'] == 'upcoming').toList();
    } else if (tabIndex == 3) {
      return _auctions.where((a) => a['status'] == 'completed' || a['status'] == 'ended').toList();
    }
    return _auctions;
  }

  String _formatRemainingTime(String? endsAtStr, [Map<String, dynamic>? auction, bool isUpcoming = false]) {
    if (auction != null) {
      final d = AuctionTimeHelper.initialRemainingFromAuction(auction, isUpcoming: isUpcoming);
      if (d.inSeconds <= 0) return isUpcoming ? 'يبدأ الآن' : 'انتهى المزاد';
      return AuctionTimeHelper.formatDuration(d);
    }
    if (endsAtStr == null) return '00:00:00';
    try {
      final endsAt = DateTime.parse(endsAtStr);
      final diff = endsAt.difference(DateTime.now());
      if (diff.isNegative) return isUpcoming ? 'يبدأ الآن' : 'انتهى المزاد';
      return AuctionTimeHelper.formatDuration(diff);
    } catch (_) {
      return '00:00:00';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('المزادات الحية', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.accent, size: 26),
            tooltip: 'إنشاء مزاد جديد',
            onPressed: () async {
              final ok = await AppHelpers.requireAuth(context, actionName: 'إنشاء مزاد جديد');
              if (!ok || !context.mounted) return;
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddAuctionScreen()),
              );
              _fetchAuctions();
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceDark,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderLight, width: 1.0),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderLight, width: 1.0),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: AppColors.accent,
              unselectedLabelColor: Colors.white60,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
              tabs: const [
                Tab(text: 'الكل'),
                Tab(text: 'المباشرة'),
                Tab(text: 'القادمة'),
                Tab(text: 'المنتهية'),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 3,
              itemBuilder: (_, __) => const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: ShimmerBox(width: double.infinity, height: 220, radius: 20),
              ),
            )
          : Column(
              children: [
                if (_auctions.any((a) => a['status'] == 'live'))
                  LiveHeaderStreamPill(
                    liveCount: _auctions.where((a) => a['status'] == 'live').length,
                  ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildAuctionsList(_getFilteredAuctions(0)),
                      _buildAuctionsList(_getFilteredAuctions(1)),
                      _buildAuctionsList(_getFilteredAuctions(2)),
                      _buildAuctionsList(_getFilteredAuctions(3)),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildAuctionsList(List<dynamic> list) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.gavel_rounded, color: Colors.white24, size: 58),
            SizedBox(height: 14),
            Text('لا توجد مزادات في هذا القسم حالياً', style: TextStyle(color: Colors.white54, fontSize: 15)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _fetchAuctions,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final auction = list[index];
          final vehicle = (auction['vehicle'] as Map<String, dynamic>?) ?? {};
          final status = auction['status']?.toString().toLowerCase() ?? 'upcoming';
          final isLive = status == 'live' || auction['is_live'] == true;
          final isUpcoming = status == 'upcoming' || auction['is_upcoming'] == true;
          final isEnded = status == 'completed' || status == 'ended' || auction['is_ended'] == true;
          final title = vehicle['ad_title'] ?? '${vehicle['make'] ?? 'مركبة'} ${vehicle['model'] ?? ''} ${vehicle['year'] ?? ''}';
          final brandName = vehicle['make'] ?? 'فورد';
          final currentBid = auction['current_bid'] ?? auction['highest_bid'] ?? auction['start_price'] ?? 0;
          final bidsCount = auction['bids_count'] ?? 0;
          final remaining = _formatRemainingTime(
            isUpcoming ? auction['starts_at'] : auction['ends_at'],
            Map<String, dynamic>.from(auction),
            isUpcoming,
          );

          return GestureDetector(
            onTap: () async {
              if (isLive) {
                final ok = await AppHelpers.requireAuth(context, actionName: 'دخول غرفة المزاد المباشر');
                if (!ok || !context.mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => LiveAuctionRoom(auctionData: auction)),
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => AuctionDetailScreen(auction: auction, auctionId: auction['id'])),
                );
              }
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isLive ? AppColors.accent.withOpacity(0.6) : AppColors.borderLight,
                  width: isLive ? 1.5 : 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Image & Badges
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                        child: AppCachedImage(
                          imageUrl: AppHelpers.getFirstVehicleImage(vehicle),
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          showWatermark: true,
                        ),
                      ),
                      // Top gradient for readable badges
                      Container(
                        height: 70,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.black.withOpacity(0.7), Colors.transparent],
                          ),
                        ),
                      ),
                      // Brand Logo in top right
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.75),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white24, width: 0.8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              BrandLogoWidget(brandName: brandName, size: 20),
                              const SizedBox(width: 6),
                              Text(brandName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11.5)),
                            ],
                          ),
                        ),
                      ),
                      // Status Badge in top left
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: isLive
                                ? const Color(0xFFFF3B30)
                                : (isEnded ? Colors.redAccent.withOpacity(0.8) : const Color(0xFFFF9500)),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isLive ? Icons.bolt_rounded : (isEnded ? Icons.flag_rounded : Icons.schedule_rounded),
                                color: Colors.white,
                                size: 13,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isLive ? 'مباشر الآن' : (isEnded ? 'منتهي' : 'قادم قريباً'),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Timer Pill
                      if (isLive)
                        Positioned(
                          bottom: 10,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.8),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.timer_outlined, color: Colors.redAccent, size: 14),
                                const SizedBox(width: 5),
                                Text(
                                  remaining,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),

                  // Auction Content Details (Flat & Clean)
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (auction['starts_at'] != null) ...[
                          const SizedBox(height: 5),
                          Builder(
                            builder: (_) {
                              String startStr = auction['starts_at'].toString();
                              try {
                                final dt = DateTime.parse(startStr).toLocal();
                                startStr = '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')} • ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                              } catch (_) {}
                              return Row(
                                children: [
                                  const Icon(Icons.event_available_rounded, size: 13.5, color: AppColors.accent),
                                  const SizedBox(width: 5),
                                  Text(
                                    'موعد البدء: $startStr',
                                    style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                        if (isLive)
                          const LiveAuctionTitleWave(statusText: 'بث حي تفاعلي ومزايدة فورية • نشط الآن'),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('السعر الحالي', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                                const SizedBox(height: 2),
                                Text(
                                  '$currentBid د.ل',
                                  style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800, fontSize: 17),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text('المشاركون', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                                const SizedBox(height: 2),
                                Text(
                                  '$bidsCount سومات',
                                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Action Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () async {
                              if (isLive) {
                                final ok = await AppHelpers.requireAuth(context, actionName: 'دخول غرفة المزاد المباشر');
                                if (!ok || !context.mounted) return;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => LiveAuctionRoom(auctionData: auction)),
                                );
                              } else {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => AuctionDetailScreen(auction: auction, auctionId: auction['id'])),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isLive ? AppColors.accent : AppColors.surfaceLight,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                isLive ? 'دخول غرفة المزاد المباشر ↗' : 'عرض تفاصيل المزاد',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isLive)
                    const LiveCardBottomGlow(isLive: true),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
