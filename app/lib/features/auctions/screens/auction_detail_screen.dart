import 'dart:async';
import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/car_specifications_widget.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/app_cached_image.dart';
import 'live_auction_room.dart';
import '../../../core/services/auction_sound_service.dart';
import '../../../core/widgets/live_auction_effects.dart';

class AuctionDetailScreen extends StatefulWidget {
  final Map<String, dynamic>? auction;
  final int? auctionId;

  const AuctionDetailScreen({super.key, this.auction, this.auctionId});

  @override
  State<AuctionDetailScreen> createState() => _AuctionDetailScreenState();
}

class _AuctionDetailScreenState extends State<AuctionDetailScreen> {
  int _selectedTabIndex = 0; // 0 for Specs, 1 for History
  final TextEditingController _bidController = TextEditingController();

  Duration _timeLeft = const Duration(hours: 2, minutes: 45, seconds: 0);
  Timer? _timer;
  Timer? _pollTimer;
  int _currentImageIndex = 0;

  late Map<String, dynamic> _vehicle;
  late double _currentBid;
  late double _startPrice;
  late int _bidsCount;
  late bool _isLive;
  late bool _isEnded;
  late String _adTitle;
  late List<String> _carImages;
  List<dynamic> _realBids = [];

  static double _safeDouble(dynamic val, [double fallback = 0.0]) {
    if (val == null) return fallback;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString()) ?? fallback;
  }

  @override
  void initState() {
    super.initState();
    _initData();
    _fetchFreshAuctionDetails();
    _startTimer();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) _fetchFreshAuctionDetails();
    });
    AuctionSoundService.startAmbientMusic();
  }

  Future<void> _fetchFreshAuctionDetails() async {
    final id = widget.auctionId ?? widget.auction?['id'];
    if (id == null) return;
    try {
      final res = await ApiClient.get('/auctions/$id');
      if (res.statusCode == 200 && res.data['auction'] != null && mounted) {
        final a = Map<String, dynamic>.from(res.data['auction']);
        setState(() {
          _adTitle = a['title']?.toString() ?? _adTitle;
          _currentBid = _safeDouble(a['current_bid'], _currentBid);
          _startPrice = _safeDouble(a['start_price'], _startPrice);
          _bidsCount = int.tryParse(a['bids_count']?.toString() ?? '') ?? _bidsCount;
          final status = a['status']?.toString().toLowerCase();
          if (status != null) {
            _isLive = status == 'live';
            _isEnded = status == 'completed' || status == 'ended';
          }
          if (a['vehicle'] is Map) {
            _vehicle = Map<String, dynamic>.from(a['vehicle'] as Map);
          }
          final imgs = AppHelpers.getVehicleImages(a);
          if (imgs.isNotEmpty) {
            _carImages = imgs;
          } else if (_vehicle.isNotEmpty) {
            final vImgs = AppHelpers.getVehicleImages(_vehicle);
            if (vImgs.isNotEmpty) {
              _carImages = vImgs;
            }
          }
          if (a['remaining_seconds'] != null) {
            final rem = int.tryParse(a['remaining_seconds'].toString()) ?? 0;
            _timeLeft = rem > 0 ? Duration(seconds: rem) : Duration.zero;
          }
          if (res.data['bids'] is List) {
            _realBids = List<dynamic>.from(res.data['bids']);
          }
        });
      }
    } catch (_) {}
  }

  void _initData() {
    final a = widget.auction ?? {};
    _vehicle = (a['vehicle'] as Map<String, dynamic>?) ?? {
      'make': 'فورد',
      'model': 'موستانج GT',
      'year': 2024,
      'condition': 'جديد / وكالة',
      'body_type': 'كوبيه رياضية',
      'exterior_color': 'فضي ميتاليك',
      'interior_color': 'جلد أسود مطرز',
      'engine_capacity': '5.0L V8',
      'mileage': '1,200',
      'fuel_type': 'بنزين',
      'transmission': 'أوتوماتيك 10 سرعات',
      'license_status': 'مرخص بلوحات',
      'technical_features': ['شاشة رقمية 13.2 بوصة', 'نظام ملاحة', 'كاميرات 360', 'نظام عادم رياضي'],
      'external_features': ['جنوط 19 إنش', 'مصابيح LED ثلاثية', 'سبويلر خلفي'],
      'internal_features': ['مقاعد ريكارو رياضية', 'تدفئة وتبريد', 'إضاءة محيطية'],
    };

    _adTitle = _vehicle['ad_title'] ?? '${_vehicle['make']} ${_vehicle['model']} ${_vehicle['year']}';
    _currentBid = _safeDouble(a['current_bid'] ?? a['highest_bid'], 135000.0);
    _startPrice = _safeDouble(a['start_price'], 120000.0);
    _bidsCount = int.tryParse(a['bids_count']?.toString() ?? '') ?? (a['bids_count'] is int ? a['bids_count'] : 4);
    final status = a['status']?.toString().toLowerCase() ?? 'upcoming';
    _isLive = status == 'live' || a['is_live'] == true;
    _isEnded = status == 'completed' || status == 'ended' || a['is_ended'] == true;

    if (a['ends_at'] != null) {
      try {
        final endsAt = DateTime.parse(a['ends_at']);
        final diff = endsAt.difference(DateTime.now());
        if (!diff.isNegative) {
          _timeLeft = diff;
        } else {
          _timeLeft = Duration.zero;
          _isEnded = true;
        }
      } catch (_) {}
    }

    final rawImgs = _vehicle['images'] ?? a['images'];
    _carImages = (rawImgs is List && rawImgs.isNotEmpty)
        ? rawImgs.map((e) => e.toString()).toList()
        : <String>[];
  }

  @override
  void dispose() {
    AuctionSoundService.stopAmbientMusic();
    _timer?.cancel();
    _pollTimer?.cancel();
    _bidController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft.inSeconds > 0) {
        if (mounted) {
          setState(() {
            _timeLeft = _timeLeft - const Duration(seconds: 1);
          });
        }
      } else {
        _timer?.cancel();
      }
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
  }

  Future<void> _showBiddingBottomSheet(BuildContext context) async {
    final ok = await AppHelpers.requireAuth(context, actionName: 'المزايدة في المزاد');
    if (!ok || !context.mounted) return;
    final nextMinBid = _currentBid + 2500;
    _bidController.text = nextMinBid.toStringAsFixed(0);
    String? inlineError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 20,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: AppColors.borderLight, width: 1.2),
              left: BorderSide(color: AppColors.borderLight, width: 1.2),
              right: BorderSide(color: AppColors.borderLight, width: 1.2),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'تقديم مزايدة جديدة في المزاد',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'السعر الحالي: ${_currentBid.toStringAsFixed(0)} د.ل | الحد الأدنى للزيادة: 100 د.ل',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _bidController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  labelText: 'قيمة مزايدتك المقترحة',
                  suffixText: 'د.ل',
                  suffixStyle: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 16),
                  filled: true,
                  fillColor: AppColors.surfaceDark,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [100, 500, 1000].map((step) {
                  return ActionChip(
                    backgroundColor: AppColors.surfaceDark,
                    side: const BorderSide(color: AppColors.borderLight),
                    label: Text('+$step د.ل', style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold)),
                    onPressed: () {
                      final cur = double.tryParse(_bidController.text) ?? nextMinBid;
                      _bidController.text = (cur + step).toStringAsFixed(0);
                    },
                  );
                }).toList(),
              ),
              if (inlineError != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.55)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(inlineError!, style: const TextStyle(color: Colors.redAccent, fontSize: 12.5, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () async {
                  final bidAmount = double.tryParse(_bidController.text.trim()) ?? 0;
                  if (bidAmount <= _currentBid) {
                    setSheetState(() {
                      inlineError = 'يجب أن تكون المزايدة أعلى من السعر الحالي (${_currentBid.toStringAsFixed(0)} د.ل)';
                    });
                    return;
                  }
                  setSheetState(() => inlineError = null);

                  Navigator.pop(sheetCtx);
                  // Post bid to MySQL API
                  try {
                    final auctionId = widget.auctionId ?? widget.auction?['id'] ?? 1;
                    final res = await ApiClient.post('/auctions/$auctionId/bid', data: {'amount': bidAmount});
                    if (res.statusCode == 200) {
                      setState(() {
                        _currentBid = bidAmount;
                        _bidsCount++;
                      });
                      _fetchFreshAuctionDetails();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('تم تسجيل مزايدتك بقيمة ${bidAmount.toStringAsFixed(0)} د.ل بنجاح'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(AppHelpers.extractErrorMessage(e, 'تعذر تسجيل المزايدة')),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
                child: const Text('تأكيد وإرسال المزايدة', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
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
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar(
              backgroundColor: AppColors.backgroundDark,
              elevation: 0,
              pinned: true,
              title: Text(_adTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
              centerTitle: true,
              actions: [
                IconButton(
                  icon: const Icon(Icons.flag_outlined, color: Colors.white70, size: 22),
                  tooltip: 'الإبلاغ عن المزاد',
                  onPressed: () => AppHelpers.showReportDialog(
                    context,
                    auctionId: widget.auctionId ?? widget.auction?['id'],
                    targetLabel: 'هذا المزاد',
                  ),
                ),
                IconButton(
                  icon: Icon(
                    !AuctionSoundService.isMuted ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                    color: !AuctionSoundService.isMuted ? Colors.greenAccent : Colors.white54,
                    size: 22,
                  ),
                  tooltip: !AuctionSoundService.isMuted ? 'كتم الصوت' : 'تشغيل الصوت',
                  onPressed: () async {
                    await AuctionSoundService.toggleMute();
                    setState(() {});
                  },
                ),
                if (_isLive)
                  IconButton(
                    icon: const Icon(Icons.bolt_rounded, color: Colors.redAccent),
                    tooltip: 'الغرفة المباشرة',
                    onPressed: () async {
                      final ok = await AppHelpers.requireAuth(context, actionName: 'دخول غرفة المزاد المباشر');
                      if (!ok || !context.mounted) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => LiveAuctionRoom(auctionData: widget.auction)),
                      );
                    },
                  ),
              ],
            ),
          ],
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Car Carousel Container (Flat & Bordered)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.borderLight, width: 1.0),
                  ),
                  child: Column(
                    children: [
                      CarouselSlider(
                        options: CarouselOptions(
                          height: 200,
                          viewportFraction: 1.0,
                          onPageChanged: (index, reason) {
                            setState(() => _currentImageIndex = index);
                          },
                        ),
                        items: (_carImages.isEmpty ? [''] : _carImages).map((imgPath) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: imgPath.isEmpty
                                ? Container(
                                    color: AppColors.surfaceLight,
                                    width: double.infinity,
                                    child: const Icon(Icons.directions_car, color: Colors.white30, size: 48),
                                  )
                                : AppCachedImage(
                                    imageUrl: imgPath,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    showWatermark: true,
                                    errorWidget: Container(
                                      color: AppColors.surfaceLight,
                                      child: const Icon(Icons.directions_car, color: Colors.white30, size: 48),
                                    ),
                                  ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: _carImages.asMap().entries.map((entry) {
                          return Container(
                            width: 7.0,
                            height: 7.0,
                            margin: const EdgeInsets.symmetric(horizontal: 3.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _currentImageIndex == entry.key ? AppColors.accent : Colors.white24,
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Auction Price & Time Info Card (Zero Shadow)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _isLive ? AppColors.accent.withOpacity(0.4) : AppColors.borderLight,
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Digital Timer Pill
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _isLive ? Colors.redAccent.withOpacity(0.5) : AppColors.borderLight,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _isLive ? Icons.bolt_rounded : Icons.timer_outlined,
                                  color: _isLive ? Colors.redAccent : AppColors.accent,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _isLive ? 'ينتهي خلال' : (_isEnded ? 'منتهي' : 'يبدأ خلال'),
                                  style: const TextStyle(color: Colors.white70, fontSize: 10.5),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _formatDuration(_timeLeft),
                              style: TextStyle(
                                color: _isLive ? Colors.redAccent : Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Current Price Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('السعر الحالي / أعلى مزايدة', style: TextStyle(color: AppColors.textSecondary, fontSize: 11.5)),
                            const SizedBox(height: 4),
                            Text(
                              '${_currentBid.toStringAsFixed(0)} د.ل',
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'افتتح بـ ${_startPrice.toStringAsFixed(0)} د.ل • $_bidsCount مزايدات • عمولة الشراء: 1%',
                              style: const TextStyle(color: Colors.white54, fontSize: 11),
                            ),
                            if ((widget.auction?['starts_at']) != null) ...[
                              const SizedBox(height: 5),
                              Builder(builder: (_) {
                                String startStr = widget.auction!['starts_at'].toString();
                                try {
                                  final dt = DateTime.parse(startStr).toLocal();
                                  startStr = '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')} • ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                                } catch (_) {}
                                return Row(
                                  children: [
                                    const Icon(Icons.schedule_rounded, size: 13, color: AppColors.accent),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        'موعد البدء: $startStr',
                                        style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                );
                              }),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isLive)
                  const LiveCardBottomGlow(isLive: true),

                const SizedBox(height: 16),

                // Bid / Live Action Button
                if (_isLive)
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: ElevatedButton.icon(
                          onPressed: () => _showBiddingBottomSheet(context),
                          icon: const Icon(Icons.gavel_rounded, color: Colors.white, size: 20),
                          label: const Text('زايد الآن', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await AppHelpers.requireAuth(context, actionName: 'دخول غرفة المزاد المباشر');
                            if (!ok || !context.mounted) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => LiveAuctionRoom(auctionData: widget.auction)),
                            );
                          },
                          icon: const Icon(Icons.videocam_rounded, color: Colors.redAccent, size: 18),
                          label: const Text('الغرفة المباشرة', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.redAccent, width: 1.0),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ],
                  )
                else if (!_isEnded)
                  ElevatedButton.icon(
                    onPressed: () => _showBiddingBottomSheet(context),
                    icon: const Icon(Icons.notifications_active_outlined, color: Colors.white, size: 20),
                    label: const Text('تسجيل الرغبة والمزايدة المسبقة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),

                const SizedBox(height: 20),

                // Specifications & History Tabs
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.borderLight, width: 1.0),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            _buildTab(0, 'المواصفات الفنية'),
                            _buildTab(1, 'سجل المزايدات الحية'),
                          ],
                        ),
                      ),
                      const Divider(color: AppColors.borderLight),
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: _selectedTabIndex == 0
                            ? CarSpecificationsWidget(vehicle: _vehicle)
                            : _buildBidHistory(),
                      ),
                    ],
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

  Widget _buildTab(int index, String title) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.surfaceLight : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white54,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBidHistory() {
    if (_realBids.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'لا توجد مزايدات مسجلة حتى الآن',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _realBids.length,
      itemBuilder: (context, index) {
        final b = _realBids[index] as Map<String, dynamic>;
        final isTop = b['is_top'] == true || index == 0;
        final userName = (b['user_name'] ?? b['name'] ?? 'مزايد').toString();
        final avatarUrl = AppHelpers.resolveMediaUrl(b['avatar']?.toString());
        final amount = _safeDouble(b['amount'], 0.0);
        final timeAgo = (b['time_ago'] ?? b['created_at'] ?? 'الآن').toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isTop ? AppColors.accent.withOpacity(0.12) : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isTop ? AppColors.accent.withOpacity(0.4) : AppColors.borderLight,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: isTop ? AppColors.accent : Colors.white24,
                    child: avatarUrl.isNotEmpty
                        ? ClipOval(
                            child: AppCachedImage(
                              imageUrl: avatarUrl,
                              width: 30,
                              height: 30,
                              fit: BoxFit.cover,
                              errorWidget: Text(
                                userName.isNotEmpty ? userName[0] : 'م',
                                style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                            ),
                          )
                        : Text(
                            userName.isNotEmpty ? userName[0] : 'م',
                            style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Text(userName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                  if (isTop) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.workspace_premium_rounded, color: AppColors.accent, size: 14),
                    const SizedBox(width: 2),
                    const Text('الأعلى', style: TextStyle(color: AppColors.accent, fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${amount.toStringAsFixed(0)} د.ل',
                      style: TextStyle(color: isTop ? AppColors.accent : Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                  Text(timeAgo, style: const TextStyle(color: Colors.white38, fontSize: 10)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
