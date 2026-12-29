import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/utils/auction_time_helper.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/auction_sound_service.dart';
import '../../../core/localization/app_translations.dart';
import '../../../core/widgets/live_auction_effects.dart';

enum UserAuctionRole { spectator, activeBidder, seller }

class LiveAuctionRoom extends StatefulWidget {
  final Map<String, dynamic>? auctionData;
  const LiveAuctionRoom({super.key, this.auctionData});

  @override
  State<LiveAuctionRoom> createState() => _LiveAuctionRoomState();
}

class _LiveAuctionRoomState extends State<LiveAuctionRoom>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  Timer? _pollTimer;
  Duration _timeLeft = Duration.zero;
  bool _hasTriggeredEndSync = false;

  UserAuctionRole _currentRole = UserAuctionRole.activeBidder;

  int _auctionId = 1;
  double _currentHighestBid = 135000;
  double _stepValue = 100;
  double _depositAmount = 5000;
  bool _isCurrentUserTopBidder = false;
  bool _isLoading = false;
  bool _showFullSpecs = false;
  int _currentImageIndex = 0;
  final PageController _pageController = PageController();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  Map<String, dynamic> _vehicle = {};

  final List<Map<String, dynamic>> _bids = [];

  @override
  void initState() {
    super.initState();
    _initAuctionData();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _startTimer();

    // تشغيل الموسيقى الحماسية لغرفة المزاد تلقائياً
    AuctionSoundService.startAmbientMusic();

    // مزامنة حية كل 3 ثوانٍ من قاعدة البيانات
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) {
        _fetchRealAuctionDetails();
      }
    });
  }

  static double _safeDouble(dynamic val, [double fallback = 0.0]) {
    if (val == null) return fallback;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString()) ?? fallback;
  }

  void _initAuctionData() {
    if (widget.auctionData != null) {
      final a = widget.auctionData!;
      _auctionId = a['id'] ?? 1;
      _currentHighestBid = _safeDouble(
        a['current_bid'] ?? a['start_price'],
        135000.0,
      );
      _stepValue = _safeDouble(a['step_value'], 2500.0);
      _depositAmount = _safeDouble(
        a['deposit_amount'] ?? a['insurance_deposit'],
        5000.0,
      );
      if (a['vehicle'] != null) {
        _vehicle = Map<String, dynamic>.from(a['vehicle']);
      }
      _timeLeft = AuctionTimeHelper.initialRemainingFromAuction(Map<String, dynamic>.from(a));
    }
    _fetchRealAuctionDetails();
  }

  Future<void> _fetchRealAuctionDetails() async {
    try {
      final res = await ApiClient.get('/auctions/$_auctionId');
      if (res.statusCode == 200 && res.data['auction'] != null && mounted) {
        final a = res.data['auction'];
        final roleStr = res.data['user_role']?.toString();
        final prevHighest = _currentHighestBid;
        final newHighest = _safeDouble(
          a['current_bid'] ?? res.data['current_highest_bid'],
          _currentHighestBid,
        );

        if (newHighest > prevHighest && prevHighest > 0) {
          AuctionSoundService.playBidPlaced();
        }

        setState(() {
          _currentHighestBid = newHighest;
          _stepValue = _safeDouble(
            a['step_value'] ?? res.data['step_value'],
            _stepValue,
          );
          _depositAmount = _safeDouble(
            a['deposit_amount'] ?? res.data['deposit_amount'],
            _depositAmount,
          );

          if (roleStr == 'seller') {
            _currentRole = UserAuctionRole.seller;
          } else if (roleStr == 'active_bidder' || roleStr == 'top_bidder') {
            _currentRole = UserAuctionRole.activeBidder;
          } else {
            _currentRole = UserAuctionRole.spectator;
          }

          if (a['vehicle'] != null) {
            _vehicle = Map<String, dynamic>.from(a['vehicle']);
          }

          if (a['remaining_seconds'] != null) {
            final rem = int.tryParse(a['remaining_seconds'].toString()) ?? 0;
            final newDur = rem > 0 ? Duration(seconds: rem) : Duration.zero;
            // إشعار بصري تلقائي عند تفعيل التمديد التلقائي Anti-Sniping
            if (_timeLeft.inSeconds > 0 && newDur.inSeconds - _timeLeft.inSeconds >= 15) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('⚡ تم تمديد وقت الحسم تلقائياً بعد آخر مزايدة!'),
                  backgroundColor: Colors.amber.shade800,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 3),
                ),
              );
            }
            _timeLeft = newDur;
            if (rem > 0) {
              _hasTriggeredEndSync = false;
              if (_timer == null || !_timer!.isActive) {
                _startTimer();
              }
            }
          }

          if (res.data['bids'] is List) {
            _bids.clear();
            for (var b in res.data['bids']) {
              final rawAvatar = b['avatar']?.toString();
              _bids.add({
                'id': b['id'],
                'name': b['user_name'] ?? b['name'] ?? 'مزايد',
                'amount': _safeDouble(b['amount'], 0.0),
                'time': b['time_ago'] ?? 'الآن',
                'is_top': b['is_top'] == true || b['is_top_bid'] == true,
                'is_me': b['is_me'] == true || b['is_current_user'] == true,
                'avatar': AppHelpers.resolveMediaUrl(rawAvatar),
              });
            }
          }

          if (_bids.isNotEmpty) {
            _isCurrentUserTopBidder = _bids.first['is_me'] == true;
          }
        });
      }
    } catch (_) {
      // Keep current state if temporary poll fails
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft.inSeconds > 0) {
        if (mounted) {
          setState(() {
            _timeLeft = _timeLeft - const Duration(seconds: 1);
          });
          if (_timeLeft.inSeconds <= 10 && _timeLeft.inSeconds > 0) {
            AuctionSoundService.playCountdownTick();
          }
        }
      } else {
        _timer?.cancel();
        AuctionSoundService.playAuctionWon();
        if (!_hasTriggeredEndSync && mounted) {
          _hasTriggeredEndSync = true;
          _fetchRealAuctionDetails();
        }
      }
    });
  }

  @override
  void dispose() {
    AuctionSoundService.stopAmbientMusic();
    _timer?.cancel();
    _pollTimer?.cancel();
    _pulseController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  List<String> _getCarImages() {
    return AppHelpers.getVehicleImages(_vehicle);
  }

  void _openFullScreenGallery(int initialIndex) {
    final images = _getCarImages();
    if (images.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Text(
              _vehicle['ad_title'] ?? 'معرض صور السيارة',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          body: PageView.builder(
            itemCount: images.length,
            controller: PageController(initialPage: initialIndex),
            itemBuilder: (context, idx) {
              final img = images[idx];
              return InteractiveViewer(
                child: Center(
                  child: AppCachedImage(imageUrl: img, fit: BoxFit.contain, showWatermark: true),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _submitBid(double amount) async {
    final ok = await AppHelpers.requireAuth(context, actionName: 'تقديم مزايدة في المزاد المباشر');
    if (!ok || !mounted) return;
    setState(() => _isLoading = true);

    try {
      final res = await ApiClient.post(
        '/auctions/$_auctionId/bid',
        data: {'amount': amount},
      );

      if (res.statusCode == 200 && mounted) {
        AuctionSoundService.playBidPlaced();
        final user = await SessionService.getUser();
        final userName = user?['name'] ?? 'أنت';

        setState(() {
          _isLoading = false;
          _currentHighestBid = amount;
          _isCurrentUserTopBidder = true;
          _currentRole = UserAuctionRole.activeBidder;
          _bids.insert(0, {
            'id': DateTime.now().millisecondsSinceEpoch,
            'name': 'أنت ($userName)',
            'amount': amount,
            'time': 'الآن',
            'is_top': true,
            'is_me': true,
            'avatar': AppHelpers.resolveMediaUrl(user?['avatar']?.toString()),
          });
          if (_bids.length > 1) {
            _bids[1]['is_top'] = false;
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'تم تسجيل مزايدتك بقيمة ${amount.toInt()} ${context.tr('currency')} وأنت الآن متصدر المزاد!',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green[700],
            duration: const Duration(seconds: 3),
          ),
        );
        return;
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppHelpers.extractErrorMessage(e)),
            backgroundColor: Colors.red[700],
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _placeQuickBid(double increment) {
    final nextBid = _currentHighestBid + increment;
    _submitBid(nextBid);
  }

  void _showCustomBidDialog() {
    final controller = TextEditingController(
      text: '${(_currentHighestBid + _stepValue).toInt()}',
    );
    String? inlineError;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
        backgroundColor: const Color(0xFF1E232E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
            Icon(Icons.edit_note, color: AppColors.accent, size: 26),
            SizedBox(width: 8),
            Text(
              'مزايدة بمبلغ مخصص',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'أدنى مزايدة مقبولة الآن: ${(_currentHighestBid + _stepValue).toInt()} د.ل',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              onChanged: (_) {
                if (inlineError != null) {
                  setDialogState(() => inlineError = null);
                }
              },
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                suffixText: 'د.ل',
                suffixStyle: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                filled: true,
                fillColor: const Color(0xFF131720),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppColors.accent,
                    width: 2,
                  ),
                ),
              ),
            ),
            if (inlineError != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.55)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        inlineError!,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () {
                final val = double.tryParse(controller.text);
                final minBid = _currentHighestBid + _stepValue;
                if (val != null && val >= minBid) {
                  Navigator.pop(ctx);
                  _submitBid(val);
                } else {
                  setDialogState(() {
                    inlineError = 'يجب أن تكون المزايدة بقيمة ${minBid.toInt()} د.ل على الأقل!';
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'تأكيد المزايدة الآن',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Future<void> _showInsuranceDepositSheet() async {
    double? availableBalance;
    bool isSubmitting = false;
    try {
      final res = await ApiClient.get('/wallet');
      if (res.statusCode == 200 && res.data['wallet'] != null) {
        availableBalance = _safeDouble(
          res.data['wallet']['available_balance'],
          0.0,
        );
      }
    } catch (_) {}

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E232E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const Center(
                child: Icon(
                  Icons.shield_outlined,
                  color: Colors.greenAccent,
                  size: 50,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'سداد تأمين دخول المزاد المباشر',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'قيمة التأمين المشروطة: ${_depositAmount.toInt()} د.ل\nيتم تجميد التأمين لضمان جدية المزايدات، ويُسترد بالكامل فور انتهاء المزاد في حال عدم الفوز.',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12.5,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: AppColors.accent,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'محفظة كار مول الإلكترونية',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            availableBalance != null
                                ? 'الرصيد المتاح: ${availableBalance.toStringAsFixed(0)} د.ل'
                                : 'اضغط للتأكد من رصيد المحفظة',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.greenAccent,
                      size: 20,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        setSheetState(() => isSubmitting = true);
                        try {
                          final res = await ApiClient.post(
                            '/auctions/$_auctionId/deposit',
                          );
                          if (res.statusCode == 200 && mounted) {
                            Navigator.pop(ctx);
                            setState(
                              () => _currentRole = UserAuctionRole.activeBidder,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'تم حجز ${_depositAmount.toInt()} د.ل تأمين دخول وتفعيل المزايدة المباشرة بنجاح',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } catch (e) {
                          setSheetState(() => isSubmitting = false);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppHelpers.extractErrorMessage(e),
                                ),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        'تأكيد حجز ${_depositAmount.toInt()} د.ل والمشاركة الآن',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SafeArea(
        child: Column(
          children: [
            // 1. الشريط العلوي: اسم المزاد + أيقونة المزاد + الشارة المتحركة + التحكم بالصوت
            _buildTopAuctionHeader(),

            // 2. المحتوى التفاعلي الرئيسي القابل للتمرير
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // معرض صور السيارة بالتمرير المباشر وزر التوسيع
                    _buildCarMediaGallery(),

                    // كارت وقت المزاد التفاعلي مع خروج الشرط التفاعلية
                    _buildAuctionCountdownTimer(),

                    // صف الإحصائيات جنباً إلى جنب (أعلى سعر + صورة المتصدر | عدد المشاهدين)
                    _buildSideBySideStatsRow(),

                    // كارت بيانات وتفاصيل السيارة المدمج (Compact Specs Card)
                    _buildVehicleSpecsCard(),

                    // سجل المزايدات المباشرة
                    _buildLiveBidsStream(),
                  ],
                ),
              ),
            ),

            // 3. شريط التحكم بالمزايدة السفلي الفعلي
            _buildBottomBiddingBar(),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 1. الشريط العلوي الاحترافي
  // ==========================================
  Widget _buildTopAuctionHeader() {
    final title =
        _vehicle['ad_title'] ??
        '${_vehicle['make'] ?? 'فورد'} ${_vehicle['model'] ?? 'موستانج'} ${_vehicle['year'] ?? ''}';
    final isEnded = _timeLeft.inSeconds <= 0;
    final isEndingSoon = !isEnded && _timeLeft.inMinutes < 30;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF11141A),
        border: Border(bottom: BorderSide(color: Colors.white10)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          // Back Button
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Auction Icon + Title
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.gavel_rounded,
                    color: AppColors.accent,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const LiveAuctionTitleWave(
                        statusText: 'بث حي تفاعلي مباشر • نشط',
                        isLive: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Animated Status Badge (أخضر نشط متحرك / أصفر سينتهي قريباً / أحمر منتهي)
          _buildStatusBadge(isEnded: isEnded, isEndingSoon: isEndingSoon),

          const SizedBox(width: 8),

          // Sound FX & Ambient Music Toggle Button
          InkWell(
            onTap: () => AppHelpers.showReportDialog(
              context,
              auctionId: _auctionId,
              targetLabel: 'هذا المزاد',
            ),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(6),
              margin: const EdgeInsets.only(left: 6),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white24, width: 0.8),
              ),
              child: const Icon(Icons.flag_outlined, color: Colors.white70, size: 17),
            ),
          ),
          InkWell(
            onTap: () async {
              final isMuted = await AuctionSoundService.toggleMute();
              setState(() {});
              if (!isMuted) {
                AuctionSoundService.playCountdownTick();
              }
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      !isMuted
                          ? 'تم تفعيل الصوت والموسيقى 🔔'
                          : 'تم كتم الصوت والموسيقى 🔇',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              }
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: !AuctionSoundService.isMuted
                    ? Colors.green.withOpacity(0.15)
                    : Colors.white10,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: !AuctionSoundService.isMuted
                      ? Colors.greenAccent.withOpacity(0.5)
                      : Colors.white24,
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    !AuctionSoundService.isMuted
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    color: !AuctionSoundService.isMuted
                        ? Colors.greenAccent
                        : Colors.white54,
                    size: 15,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    !AuctionSoundService.isMuted ? 'صوت' : 'كتم',
                    style: TextStyle(
                      color: !AuctionSoundService.isMuted
                          ? Colors.greenAccent
                          : Colors.white54,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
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

  Widget _buildStatusBadge({
    required bool isEnded,
    required bool isEndingSoon,
  }) {
    if (isEnded) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.2),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.redAccent.withOpacity(0.6)),
        ),
        child: const Text(
          'منتهي',
          style: TextStyle(
            color: Colors.redAccent,
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    if (isEndingSoon) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.amber.withOpacity(0.2),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.amberAccent.withOpacity(0.6)),
        ),
        child: const Text(
          'سينتهي قريباً',
          style: TextStyle(
            color: Colors.amberAccent,
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    // Active Live Pulse Badge
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.greenAccent.withOpacity(0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: _pulseAnimation,
            child: Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: Colors.greenAccent,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 5),
          const Text(
            'نشط مباشر',
            style: TextStyle(
              color: Colors.greenAccent,
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 2. معرض صور السيارة بالتمرير والتوسيع
  // ==========================================
  Widget _buildCarMediaGallery() {
    final images = _getCarImages();

    return Container(
      height: 220,
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF141822),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            // Horizontal Swipeable Images
            if (images.isEmpty)
              const Center(
                child: Icon(
                  Icons.directions_car_rounded,
                  color: Colors.white24,
                  size: 64,
                ),
              )
            else
              PageView.builder(
                controller: _pageController,
                itemCount: images.length,
                onPageChanged: (idx) =>
                    setState(() => _currentImageIndex = idx),
                itemBuilder: (context, index) {
                  final img = images[index];
                  return GestureDetector(
                    onTap: () => _openFullScreenGallery(index),
                    child: AppCachedImage(
                      imageUrl: img,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      showWatermark: true,
                    ),
                  );
                },
              ),

            // Top Gradient Shadow
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 40,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.black.withOpacity(0.6), Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            // Fullscreen Expand Button on Thumbnail
            Positioned(
              top: 10,
              left: 10,
              child: InkWell(
                onTap: () => _openFullScreenGallery(_currentImageIndex),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.65),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white24, width: 0.8),
                  ),
                  child: Row(
                    children: const [
                      Icon(
                        Icons.zoom_out_map_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'توسيع الصور',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Image Counter Dots / Badge
            Positioned(
              bottom: 10,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white24),
                ),
                child: Text(
                  '${_currentImageIndex + 1} / ${images.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            // Live Animated Bottom Shimmer Glow
            const Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: LiveCardBottomGlow(isLive: true),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 3. عداد وقت المزاد التفاعلي الراقي (مع خروج الشرط التفاعلية)
  // ==========================================
  Widget _buildAuctionCountdownTimer() {
    return InteractiveAuctionCountdownTimerCard(
      timeLeft: _timeLeft,
      formatDuration: _formatDuration,
    );
  }

  // ==========================================
  // 4. صف الإحصائيات جنباً إلى جنب (أعلى سعر + صورة المتصدر | عدد المشاهدين)
  // ==========================================
  Widget _buildSideBySideStatsRow() {
    final topBid = _bids.isNotEmpty ? _bids.first : null;
    final topBidderName = topBid != null
        ? (topBid['is_me'] == true ? 'أنت (المتصدر)' : topBid['name'])
        : 'لا توجد مزايدات بعد';
    final topBidderAvatar = AppHelpers.resolveMediaUrl(
      topBid?['avatar']?.toString(),
    );
    final topBidderInitial =
        (topBidderName.toString().isNotEmpty && topBid != null)
        ? topBidderName.toString()[0]
        : 'م';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        children: [
          // البطاقة 1: أعلى سعر حالي + صورة المزايد المتصدر
          Expanded(
            flex: 6,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B2230), Color(0xFF141924)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.amber.withOpacity(0.6),
                  width: 1.2,
                ),
              ),
              child: Row(
                children: [
                  // صورة المزايد الأعلى سعراً
                  Stack(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.amber, width: 2.0),
                        ),
                        child: ClipOval(
                          child: topBidderAvatar.isNotEmpty
                              ? AppCachedImage(
                                  imageUrl: topBidderAvatar,
                                  fit: BoxFit.cover,
                                  errorWidget: Center(
                                    child: Text(
                                      topBidderInitial,
                                      style: const TextStyle(
                                        color: Colors.amber,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                )
                              : Container(
                                  color: Colors.white10,
                                  child: Center(
                                    child: Text(
                                      topBidderInitial,
                                      style: const TextStyle(
                                        color: Colors.amber,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.amber,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.star_rounded,
                            size: 10,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),

                  // تفاصيل أعلى مزايدة
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'أعلى مزايدة (المتصدر)',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 10.5,
                          ),
                        ),
                        const SizedBox(height: 1),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${_currentHighestBid.toInt()} د.ل',
                            style: const TextStyle(
                              color: Colors.amber,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          topBidderName,
                          style: TextStyle(
                            color: topBid?['is_me'] == true
                                ? Colors.greenAccent
                                : Colors.white70,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8),

          // البطاقة 2: عدد المشاهدين ونشاط المزاد
          Expanded(
            flex: 4,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF141824),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.remove_red_eye_rounded,
                        color: Colors.tealAccent,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          '154 يشاهدون',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.gavel_rounded,
                        color: AppColors.accent,
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${_bids.length} مزايدة',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'أدنى رفعة: +${_stepValue.toInt()}',
                    style: const TextStyle(
                      color: Colors.amber,
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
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

  // ==========================================
  // 5. كارت بيانات ومواصفات السيارة المدمج (Compact Specs Card)
  // ==========================================
  Widget _buildVehicleSpecsCard() {
    final year = _vehicle['year']?.toString() ?? '2024';
    final transmission = _vehicle['transmission'] ?? 'أوتوماتيك';
    final mileage = _vehicle['mileage'] != null
        ? '${_vehicle['mileage']} كم'
        : '14,000 كم';
    final fuel = _vehicle['fuel_type'] ?? 'بنزين';
    final city = _vehicle['city'] ?? 'طرابلس';
    final engine = _vehicle['engine_capacity'] ?? '5.0L V8';
    final condition = _vehicle['condition'] ?? 'مستعمل مميز';
    final specs = _vehicle['regional_specs'] ?? 'مواصفات خليجية';

    List<String> features = [];
    if (_vehicle['features'] is List) {
      features = List<String>.from(_vehicle['features']);
    } else {
      features = [
        'كاميرا 360°',
        'حساسات أمامية وخلفية',
        'مقاعد جلد فاخرة',
        'شاشة ملاحة',
        'مثبت سرعة',
      ];
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF131722),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Toggle Row
          InkWell(
            onTap: () => setState(() => _showFullSpecs = !_showFullSpecs),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.directions_car_rounded,
                      color: AppColors.accent,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'مواصفات وتفاصيل السيارة (مثل الإعلان)',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(
                    _showFullSpecs
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: Colors.white70,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),

          // Main Compact Specs Grid (Always visible compact row)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildSpecPill(Icons.calendar_today_rounded, year),
                _buildSpecPill(Icons.speed_rounded, mileage),
                _buildSpecPill(Icons.settings_suggest_rounded, transmission),
                _buildSpecPill(Icons.local_gas_station_rounded, fuel),
                _buildSpecPill(Icons.electric_bolt_rounded, engine),
                _buildSpecPill(Icons.location_on_rounded, city),
              ],
            ),
          ),

          // Collapsible Detailed Specifications & Features
          if (_showFullSpecs) ...[
            const Divider(color: Colors.white10, height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _buildDetailBadge('الحالة:', condition),
                      const SizedBox(width: 10),
                      _buildDetailBadge('المواصفات:', specs),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'المميزات والتجهيزات:',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: features.map((feat) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.accent,
                              size: 12,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              feat,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSpecPill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.accent, size: 13),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailBadge(String key, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              key,
              style: const TextStyle(color: Colors.white38, fontSize: 10),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 6. سجل المزايدات المباشرة
  // ==========================================
  Widget _buildLiveBidsStream() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF12151E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(
                    Icons.history_rounded,
                    color: AppColors.accent,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'سجل المزايدات الحية',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Text(
                '${_bids.length} مزايدة مسجلة',
                style: const TextStyle(color: Colors.white54, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_bids.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'لا توجد مزايدات بعد، كن أول من يفتتح المزايدة!',
                  style: TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _bids.length > 5 ? 5 : _bids.length,
              separatorBuilder: (_, __) =>
                  const Divider(color: Colors.white10, height: 12),
              itemBuilder: (context, index) {
                final bid = _bids[index];
                final isTop = bid['is_top'] == true;
                final isMe = bid['is_me'] == true;
                final bAvatar = bid['avatar']?.toString() ?? '';

                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isTop ? Colors.amber : Colors.white24,
                            width: 1.5,
                          ),
                        ),
                        child: ClipOval(
                          child: bAvatar.startsWith('http')
                              ? AppCachedImage(
                                  imageUrl: bAvatar,
                                  fit: BoxFit.cover,
                                  errorWidget: Text(
                                    (bid['name'] as String).isNotEmpty
                                        ? (bid['name'] as String)[0]
                                        : 'U',
                                    style: TextStyle(
                                      color: isTop
                                          ? Colors.amber
                                          : Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Text(
                                    (bid['name'] as String).isNotEmpty
                                        ? (bid['name'] as String)[0]
                                        : 'U',
                                    style: TextStyle(
                                      color: isTop
                                          ? Colors.amber
                                          : Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bid['name'] ?? '',
                              style: TextStyle(
                                color: isMe
                                    ? Colors.greenAccent
                                    : (isTop ? Colors.amber : Colors.white),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              bid['time'] ?? 'الآن',
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${(bid['amount'] as double).toInt()} د.ل',
                        style: TextStyle(
                          color: isTop
                              ? Colors.amber
                              : (isMe ? Colors.greenAccent : Colors.white),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // ==========================================
  // 7. شريط المزايدة السفلي المخصص
  // ==========================================
  Future<void> _endAuctionAsSeller() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiClient.post('/auctions/$_auctionId/end');
      if (res.statusCode == 200 && mounted) {
        _timer?.cancel();
        _pollTimer?.cancel();
        setState(() {
          _isLoading = false;
          _timeLeft = Duration.zero;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إنهاء وترسية المزاد بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppHelpers.extractErrorMessage(e)),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Widget _buildBottomBiddingBar() {
    if (_currentRole == UserAuctionRole.seller) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: const BoxDecoration(
          color: Color(0xFF171B26),
          border: Border(top: BorderSide(color: Colors.white12)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'أنت البائع (صاحب المزاد)',
                    style: TextStyle(
                      color: Colors.amber,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'أعلى سعر حالي: ${_currentHighestBid.toInt()} د.ل',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _endAuctionAsSeller,
              icon: const Icon(
                Icons.gavel_rounded,
                size: 16,
                color: Colors.white,
              ),
              label: const Text(
                'إنهاء وترسية المزاد الآن',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_currentRole == UserAuctionRole.spectator) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: const BoxDecoration(
          color: Color(0xFF171B26),
          border: Border(top: BorderSide(color: Colors.white12)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'المزايدة مقفلة',
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                  Text(
                    'تأمين الدخول: ${_depositAmount.toInt()} د.ل',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: _showInsuranceDepositSheet,
              icon: const Icon(
                Icons.shield_rounded,
                size: 16,
                color: Colors.white,
              ),
              label: const Text(
                'دفع التأمين والمزايدة',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Active Bidder Bar
    final step1 = _stepValue > 0 ? _stepValue : 100.0;
    final step2 = step1 * 2;
    final step5 = step1 * 5;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF171B26),
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildQuickBidButton('+${step1.toInt()} د.ل', step1),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildQuickBidButton('+${step2.toInt()} د.ل', step2),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildQuickBidButton('+${step5.toInt()} د.ل', step5),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: _showCustomBidDialog,
                icon: const Icon(
                  Icons.edit_note,
                  color: AppColors.accent,
                  size: 28,
                ),
                tooltip: 'مزايدة بمبلغ مخصص',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white10,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickBidButton(String label, double increment) {
    return ElevatedButton(
      onPressed: _isLoading ? null : () => _placeQuickBid(increment),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accent,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 2,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12.5,
          ),
          maxLines: 1,
        ),
      ),
    );
  }
}
