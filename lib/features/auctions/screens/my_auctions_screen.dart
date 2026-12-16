import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/app_cached_image.dart';
import 'live_auction_room.dart';

class MyAuctionsScreen extends StatefulWidget {
  const MyAuctionsScreen({super.key});

  @override
  State<MyAuctionsScreen> createState() => _MyAuctionsScreenState();
}

class _MyAuctionsScreenState extends State<MyAuctionsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  List<dynamic> _listedAuctions = [];
  List<dynamic> _biddedAuctions = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchMyAuctions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchMyAuctions() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiClient.get('/my-auctions');
      if (res.statusCode == 200 && res.data['data'] != null && mounted) {
        final d = res.data['data'];
        setState(() {
          _listedAuctions = d['listed_auctions'] ?? [];
          _biddedAuctions = d['bidded_auctions'] ?? [];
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

  Future<void> _awardAndEndAuction(dynamic auction) async {
    final highestBid = auction['highest_bid'] ?? auction['current_bid'] ?? 0;
    final topBidder = auction['top_bidder'];
    final bidderName = topBidder != null ? topBidder['name'] : 'أعلى مزايد';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E232E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: const [
            Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 24),
            SizedBox(width: 8),
            Text('ترسية واختيار الفائز', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'هل تود قبول العرض الأعلى الحالي بقيمة ${highestBid.toInt()} د.ل وترسية السيارة لصالح ($bidderName) وإنهاء المزاد رسمياً في قاعدة البيانات؟',
          style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('تراجع', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700]),
            child: const Text('تأكيد الترسية والبيع', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await ApiClient.post('/auctions/${auction['id']}/end');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text('ألف مبروك! تم إنهاء المزاد وتوثيق الترسية لصالح $bidderName بنجاح')),
              ],
            ),
            backgroundColor: Colors.green[700],
            duration: const Duration(seconds: 4),
          ),
        );
        _fetchMyAuctions();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إنهاء المزاد: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showContactWinnerModal(dynamic auction) {
    final bidder = auction['top_bidder'];
    if (bidder == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يوجد مزايد فائز أو متصدر حالياً للتواصل معه')),
      );
      return;
    }
    final name = (bidder['name'] ?? 'الفائز').toString();
    final phone = (bidder['phone'] ?? '').toString();
    final avatarUrl = AppHelpers.resolveMediaUrl(bidder['avatar']?.toString());
    final highestBid = auction['highest_bid'] ?? auction['current_bid'] ?? 0;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B202C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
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
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.amber,
                  child: avatarUrl.isNotEmpty
                      ? ClipOval(
                          child: AppCachedImage(
                            imageUrl: avatarUrl,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            errorWidget: Text(
                              name.isNotEmpty ? name[0] : 'U',
                              style: const TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                        )
                      : Text(
                          name.isNotEmpty ? name[0] : 'U',
                          style: const TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text('العرض الفائز: ${highestBid.toInt()} د.ل', style: const TextStyle(color: Colors.amber, fontSize: 13, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                  child: const Text('متصدر المزاد', style: TextStyle(color: Colors.greenAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.phone_iphone_rounded, color: AppColors.accent, size: 22),
                  const SizedBox(width: 10),
                  Text(phone.isNotEmpty ? phone : 'رقم الهاتف غير متاح', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                  const Spacer(),
                  if (phone.isNotEmpty)
                    const Text('مفعل للاتصال', style: TextStyle(color: Colors.white54, fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: phone.isEmpty
                        ? null
                        : () {
                            Navigator.pop(ctx);
                            AppHelpers.callPhone(context, phone);
                          },
                    icon: const Icon(Icons.call, color: Colors.white, size: 18),
                    label: const Text('اتصال مباشر', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[700],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: phone.isEmpty
                        ? null
                        : () {
                            Navigator.pop(ctx);
                            AppHelpers.openWhatsApp(context, phone, message: 'مرحباً $name، بخصوص المزاد في كار مول');
                          },
                    icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.greenAccent, size: 18),
                    label: const Text('واتساب', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.greenAccent),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('مزاداتي', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accent,
          labelColor: AppColors.accent,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: 'سياراتي المعروضة (كبائع)'),
            Tab(text: 'مشاركاتي كمزايد'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildSellerAuctionsList(),
                _buildBidderAuctionsList(),
              ],
            ),
    );
  }

  // ==========================================
  // قائمة سياراتي المعروضة بالمزاد (لوحة تحكم صاحب المزاد)
  // ==========================================
  Widget _buildSellerAuctionsList() {
    if (_listedAuctions.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchMyAuctions,
        color: AppColors.accent,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            Center(
              child: Column(
                children: [
                  Icon(Icons.storefront_rounded, color: Colors.white24, size: 54),
                  SizedBox(height: 14),
                  Text('لم تقم بعرض أي سيارة في المزاد بعد', style: TextStyle(color: Colors.white54, fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchMyAuctions,
      color: AppColors.accent,
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: _listedAuctions.length,
        itemBuilder: (context, index) {
          final auction = _listedAuctions[index];
          final vehicle = (auction['vehicle'] as Map<String, dynamic>?) ?? {};
          final title = vehicle['ad_title'] ?? '${vehicle['make'] ?? ''} ${vehicle['model'] ?? ''} ${vehicle['year'] ?? ''}';
          final highestBid = auction['highest_bid'] ?? auction['current_bid'] ?? 0;
          final statusStr = (auction['status'] ?? 'pending').toString();
          final isCompleted = statusStr == 'completed';
          final isPending = statusStr == 'pending';
          final isRejected = statusStr == 'rejected';
          final isUpcoming = statusStr == 'upcoming';
          final Color statusColor = isCompleted
              ? Colors.greenAccent
              : (isPending ? Colors.orangeAccent : (isRejected ? Colors.redAccent : (isUpcoming ? Colors.amber : Colors.redAccent)));
          final String statusText = isCompleted
              ? 'تمت الترسية والبيع'
              : (isPending
                  ? '⏳ قيد المراجعة'
                  : (isRejected ? '❌ مرفوض' : (isUpcoming ? '🟡 مجدول' : 'مباشر الآن')));
          final topBidder = auction['top_bidder'];
          final bidderName = topBidder != null ? topBidder['name'] : 'لا توجد مزايدات بعد';

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF161A24),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isCompleted ? Colors.green.withOpacity(0.5) : AppColors.accent.withOpacity(0.5),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Row (Car info + Status)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AppCachedImage(
                        imageUrl: AppHelpers.getFirstVehicleImage(vehicle),
                        width: 76,
                        height: 76,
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
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: statusColor.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: statusColor),
                                ),
                                child: Text(
                                  statusText,
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'أعلى مزايدة حالية: ${highestBid.toInt()} د.ل',
                            style: const TextStyle(color: Colors.amber, fontSize: 13.5, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'المتصدر: $bidderName',
                            style: const TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                const Divider(color: Colors.white10),
                const SizedBox(height: 10),

                // Seller Control Actions (اختيار الفائز / التواصل / دخول الغرفة)
                Row(
                  children: [
                    // زر اختيار الفائز وترسية المزاد
                    Expanded(
                      flex: 5,
                      child: ElevatedButton.icon(
                        onPressed: isCompleted ? null : () => _awardAndEndAuction(auction),
                        icon: const Icon(Icons.done_all_rounded, size: 16, color: Colors.white),
                        label: Text(
                          isCompleted ? 'تمت الترسية' : 'ترسية واختيار الفائز',
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green[700],
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // زر التواصل مع الفائز
                    Expanded(
                      flex: 4,
                      child: OutlinedButton.icon(
                        onPressed: () => _showContactWinnerModal(auction),
                        icon: const Icon(Icons.call_rounded, size: 15, color: Colors.white),
                        label: const Text('تواصل', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // زر معاينة غرفة المزاد
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => LiveAuctionRoom(auctionData: auction),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.accent.withOpacity(0.5)),
                        ),
                        child: const Icon(Icons.open_in_new_rounded, color: AppColors.accent, size: 18),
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
  }

  // ==========================================
  // قائمة مشاركاتي كمزايد
  // ==========================================
  Widget _buildBidderAuctionsList() {
    if (_biddedAuctions.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchMyAuctions,
        color: AppColors.accent,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            Center(
              child: Column(
                children: [
                  Icon(Icons.gavel_rounded, color: Colors.white24, size: 54),
                  SizedBox(height: 14),
                  Text('لم تشارك في أي مزاد بعد', style: TextStyle(color: Colors.white54, fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchMyAuctions,
      color: AppColors.accent,
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: _biddedAuctions.length,
        itemBuilder: (context, index) {
          final auction = _biddedAuctions[index];
          final vehicle = (auction['vehicle'] as Map<String, dynamic>?) ?? {};
          final title = vehicle['ad_title'] ?? '${vehicle['make'] ?? ''} ${vehicle['model'] ?? ''}';
          final myBid = auction['my_highest_bid'] ?? 0;
          final currentTop = auction['current_highest_bid'] ?? 0;
          final isTop = auction['is_top'] == true;
          final isWinner = auction['is_winner'] == true;

          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF161A24),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isWinner ? Colors.green : (isTop ? Colors.amber : Colors.white12),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AppCachedImage(
                    imageUrl: AppHelpers.getFirstVehicleImage(vehicle),
                    width: 70,
                    height: 70,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                      const SizedBox(height: 4),
                      Text('مزايدتك: ${myBid.toInt()} د.ل', style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold)),
                      Text('أعلى مزايدة: ${currentTop.toInt()} د.ل', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => LiveAuctionRoom(auctionData: auction),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isWinner ? Colors.green[700] : (isTop ? Colors.amber[800] : AppColors.accent),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(
                    isWinner ? 'فزت بها 🎉' : (isTop ? 'أنت المتصدر 👑' : 'متابعة المزاد'),
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
