import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/services/session_service.dart';
import '../../../core/localization/app_translations.dart';

class PackagesScreen extends StatefulWidget {
  final String? initialAccountType;
  const PackagesScreen({super.key, this.initialAccountType});

  @override
  State<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends State<PackagesScreen> {
  // 'individual' or 'showroom'
  String _selectedTab = 'individual';
  bool _isLoading = true;
  List<dynamic> _plans = [];
  Map<String, dynamic>? _quota;
  int? _subscribingPlanId;

  @override
  void initState() {
    super.initState();
    _initUserData();
  }

  Future<void> _initUserData() async {
    final user = await SessionService.getUser();

    if (widget.initialAccountType != null) {
      _selectedTab = widget.initialAccountType!;
    } else if (user != null && user['account_type'] == 'showroom') {
      _selectedTab = 'showroom';
    } else {
      _selectedTab = 'individual';
    }

    await _fetchPlans();
  }

  Future<void> _fetchPlans() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get(
        '/subscription-plans',
        queryParameters: {'account_type': _selectedTab},
      );

      if (response.statusCode == 200 &&
          response.data['data'] != null &&
          mounted) {
        setState(() {
          _plans = response.data['data'];
          _quota = response.data['quota'] is Map
              ? Map<String, dynamic>.from(response.data['quota'])
              : null;
          _isLoading = false;
        });
        return;
      }
    } catch (_) {
      // Fallback seamlessly to local verified plans if network fails
    }

    if (mounted) {
      _applyFallbackPlans();
      setState(() => _isLoading = false);
    }
  }

  void _applyFallbackPlans() {
    if (_selectedTab == 'individual') {
      _plans = [
        {
          'id': 1,
          'name_ar': 'الباقة الفضية',
          'slug': 'individual_silver',
          'price': 50.0,
          'original_price': 75.0,
          'duration_days': 30,
          'icon_name': 'shield',
          'color_hex': '#94A3B8',
          'badge_text': 'اقتصادية ومناسبة',
          'is_featured': false,
          'features': [
            'إضافة حتى 5 إعلانات سيارات شهرياً',
            'إعلان واحد مميز يظهر في مقدمة البحث',
            'ظهور مباشر في قسم السيارات المتاحة',
            'دعم فني سريع عبر الواتساب',
          ],
        },
        {
          'id': 2,
          'name_ar': 'الباقة الذهبية',
          'slug': 'individual_gold',
          'price': 120.0,
          'original_price': 160.0,
          'duration_days': 30,
          'icon_name': 'star',
          'color_hex': '#FFB800',
          'badge_text': 'الأكثر مبيعاً',
          'is_featured': true,
          'features': [
            'إضافة حتى 20 إعلان سيارة شهرياً',
            '4 إعلانات مميزة مثبتة في الأعلى',
            'إمكانية إنشاء مزاد مباشر واحد شهرياً',
            'شارة مستخدم موثق مميز على الحساب',
            'إحصائيات تفصيلية لعدد المشاهدات والاتصالات',
          ],
        },
        {
          'id': 3,
          'name_ar': 'باقة سوبر ذهب',
          'slug': 'individual_super_gold',
          'price': 220.0,
          'original_price': 300.0,
          'duration_days': 30,
          'icon_name': 'diamond',
          'color_hex': '#FF6B00',
          'badge_text': 'أعلى باقة للأفراد',
          'is_featured': true,
          'features': [
            'إعلانات غير محدودة طوال فترة الاشتراك',
            '10 إعلانات مميزة تظهر بشريط VIP الذهبي',
            'إمكانية إنشاء حتى 4 مزادات مباشرة شهرياً',
            'أولوية ظهور العروض في الصفحة الرئيسية',
            'شارة سوبر ذهب الحصرية للمستخدمين المتميزين',
            'مدير دعم فني شخصي متاح 24/7',
          ],
        },
      ];
    } else {
      // Single Super Gold Showroom package
      _plans = [
        {
          'id': 4,
          'name_ar': 'باقة سوبر ذهب (VIP المعارض والشركات)',
          'slug': 'showroom_super_gold',
          'price': 450.0,
          'original_price': 600.0,
          'duration_days': 30,
          'icon_name': 'storefront',
          'color_hex': '#FFD700',
          'badge_text': 'الحل الشامل للمعارض والوكلاء',
          'is_featured': true,
          'features': [
            'إضافة إعلانات سيارات غير محدودة لمعرضك',
            'جميع الإعلانات مميزة ومثبتة تلقائياً في صدارة البحث',
            'إدارة حتى 5 فروع وحسابات للموظفين وممثلي المبيعات',
            'صلاحية تنظيم مزادات حية غير محدودة مع لوحة تحكم فورية',
            'لوحة تحكم إدارية كاملة (Filament Admin) لإدارة المخزون والمبيعات',
            'صفحة معرض رسمية موثقة برابط خاص وشعار معتمد',
            'تنبيهات فورية عند إضافة أي مشتري لطلب سيارة في مدينتك',
            'مدير حساب تنفيذي ودعم VIP على مدار الساعة',
          ],
        },
      ];
    }
  }

  Future<void> _handleSubscribe(Map<String, dynamic> plan) async {
    final planName = plan['name_ar'];
    final price = double.tryParse(plan['price'].toString()) ?? 0;
    final user = await SessionService.getUser();
    final isShowroomPlan = plan['account_type'] == 'showroom' ||
        plan['slug'] == 'showroom_super_gold' ||
        price >= 450;
    if (isShowroomPlan && (user == null || (user['account_type'] != 'showroom' && user['account_type'] != 'admin'))) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('باقة 450 د.ل مخصصة حصرياً لحسابات المعارض والشركات المعتمدة فقط.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Apple App Store Compliance (Guideline 3.1.1 / 3.1.3(e)):
    // Commercial showroom/enterprise services on iOS coordinate directly via support rather than unapproved non-IAP digital billing.
    if (!kIsWeb && Platform.isIOS) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.borderLight, width: 1.0),
          ),
          title: Row(
            children: [
              const Icon(Icons.support_agent_rounded, color: AppColors.accent),
              const SizedBox(width: 8),
              Text('تفعيل باقة $planName', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
            ],
          ),
          content: Text(
            'باقات المعارض والأعضاء التجارية يتم تفعيلها بالتعاقد المباشر مع فريق دعم CarMall.\nهل ترغب في التواصل مع فريق الدعم لطلب التفعيل؟',
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13.5, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إغلاق', style: GoogleFonts.cairo(color: Colors.white54)),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                launchUrl(Uri.parse('https://carmall.online/support'), mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.open_in_new, size: 16, color: Colors.white),
              label: Text('التواصل مع الدعم', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white)),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            ),
          ],
        ),
      );
      return;
    }

    final ok = await AppHelpers.requireAuth(context, actionName: 'الترقية والاشتراك في الباقات');
    if (!ok || !mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderLight, width: 1.0),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.accent,
            ),
            const SizedBox(width: 8),
            Text(
              'تأكيد الاشتراك',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'هل ترغب في الاشتراك في $planName بقيمة $price د.ل لمدة ${plan['duration_days']} يوماً؟',
              style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Colors.greenAccent,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'سيتم خصم المبلغ مباشرة من رصيد محفظتك',
                    style: GoogleFonts.cairo(
                      color: Colors.white60,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'إلغاء',
              style: GoogleFonts.cairo(color: Colors.white54),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child: Text(
              'تأكيد والترقية الآن',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _subscribingPlanId = plan['id']);

    try {
      final response = await ApiClient.post(
        '/subscriptions/subscribe',
        data: {
          'plan_id': plan['id'],
        },
      );

      if (mounted) {
        setState(() {
          _subscribingPlanId = null;
          if (response.data['data']?['quota'] is Map) {
            _quota = Map<String, dynamic>.from(response.data['data']['quota']);
          }
        });
        final msg = response.data['message'] ?? 'تم تفعيل الاشتراك بنجاح!';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              msg,
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.green.shade800,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _subscribingPlanId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppHelpers.extractErrorMessage(e),
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  IconData _getVectorIcon(String? iconName) {
    switch (iconName) {
      case 'shield':
        return Icons.shield_rounded;
      case 'star':
        return Icons.star_rounded;
      case 'diamond':
        return Icons.diamond_rounded;
      case 'storefront':
        return Icons.storefront_rounded;
      default:
        return Icons.workspace_premium_rounded;
    }
  }

  Color _parseColor(String? hexString, Color fallback) {
    if (hexString == null || hexString.isEmpty) return fallback;
    try {
      final clean = hexString.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: Text(
          'باقات الاشتراك والترقية',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            // Segmented Switcher (أفراد vs معارض)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTabButton(
                        title: 'حسابات الأفراد (3 باقات)',
                        icon: Icons.person_rounded,
                        tabKey: 'individual',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _buildTabButton(
                        title: 'الشركات والمعارض (VIP)',
                        icon: Icons.storefront_rounded,
                        tabKey: 'showroom',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Content
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.accent),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header Info
                          Text(
                            _selectedTab == 'individual'
                                ? 'اختر باقة الترقية المناسبة لاحتياجاتك'
                                : 'الباقة الحصرية الشاملة لمعارض وشركات السيارات',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _selectedTab == 'individual'
                                ? 'خيارات مرنة للأفراد من نشر الإعلانات والمزادات إلى الظهور بصدارة البحث'
                                : 'حل متكامل لإدارة المخزون، المزادات المباشرة، وحسابات الموظفين بكفاءة تامة',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cairo(
                              fontSize: 12.5,
                              color: Colors.white54,
                            ),
                          ),
                          const SizedBox(height: 16),

                          if (_quota != null) _buildQuotaBanner(_quota!),

                          // Packages Cards List
                          ..._plans.map((plan) => _buildPackageCard(plan)),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton({
    required String title,
    required IconData icon,
    required String tabKey,
  }) {
    final isSelected = _selectedTab == tabKey;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        if (_selectedTab != tabKey) {
          setState(() => _selectedTab = tabKey);
          _fetchPlans();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: isSelected ? Colors.white : Colors.white60,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: GoogleFonts.cairo(
                color: isSelected ? Colors.white : Colors.white60,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuotaBanner(Map<String, dynamic> quota) {
    final planName = quota['plan_name']?.toString() ?? 'الباقة المجانية';
    final hasSub = quota['has_active_subscription'] == true;
    final maxAds = int.tryParse('${quota['max_ads'] ?? 3}') ?? 3;
    final remAds = int.tryParse('${quota['remaining_ads'] ?? 0}') ?? 0;
    final maxAuc = int.tryParse('${quota['max_auctions'] ?? 0}') ?? 0;
    final remAuc = int.tryParse('${quota['remaining_auctions'] ?? 0}') ?? 0;
    final endsAt = quota['ends_at']?.toString().split('T').first;

    String fmt(int rem, int max) => max < 0 ? 'غير محدود' : '$rem / $max';

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: hasSub
              ? [AppColors.accent.withOpacity(0.18), const Color(0xFF1A2234)]
              : [const Color(0xFF1E293B), const Color(0xFF141822)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasSub ? AppColors.accent.withOpacity(0.55) : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasSub ? Icons.verified_rounded : Icons.workspace_premium_outlined,
                color: hasSub ? AppColors.accent : Colors.white70,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasSub ? 'باقتك المفعّلة: $planName' : 'باقتك الحالية: $planName',
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (endsAt != null && hasSub)
                Text(
                  'حتى $endsAt',
                  style: GoogleFonts.cairo(color: Colors.amberAccent, fontSize: 11, fontWeight: FontWeight.bold),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildQuotaPill('إعلانات متبقية', fmt(remAds, maxAds), Icons.directions_car_rounded),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildQuotaPill('مزادات متبقية', fmt(remAuc, maxAuc), Icons.gavel_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuotaPill(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent, size: 15),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: GoogleFonts.cairo(color: Colors.white54, fontSize: 10)),
                Text(value, style: GoogleFonts.cairo(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackageCard(Map<String, dynamic> plan) {
    final title = plan['name_ar'] ?? '';
    final price = plan['price']?.toString() ?? '0';
    final originalPrice = plan['original_price']?.toString();
    final badge = plan['badge_text'];
    final iconName = plan['icon_name'];
    final iconData = _getVectorIcon(iconName);
    final accentColor = _parseColor(plan['color_hex'], AppColors.accent);
    final isFeatured = plan['is_featured'] == true;
    final isSubscribing = _subscribingPlanId == plan['id'];

    List<String> features = [];
    if (plan['features'] is List) {
      features = List<String>.from(plan['features']);
    }

    final btnBgColor = isFeatured ? accentColor : const Color(0xFF1E293B);
    final isBrightBg = btnBgColor.computeLuminance() > 0.45;
    final btnTextColor = isBrightBg ? const Color(0xFF0F172A) : Colors.white;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isFeatured
              ? accentColor.withOpacity(0.8)
              : AppColors.borderLight,
          width: isFeatured ? 1.6 : 1.0,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title & Icon Header (Fixed: Expanded prevents RIGHT OVERFLOWED on long plan titles)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(iconData, color: accentColor, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'اشتراك ${plan['duration_days'] ?? 30} يوماً',
                            style: GoogleFonts.cairo(
                              color: Colors.white54,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Pricing Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$price د.ل',
                      style: GoogleFonts.cairo(
                        color: accentColor,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '/ شهرياً',
                      style: GoogleFonts.cairo(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                    if (originalPrice != null && originalPrice.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Text(
                        '$originalPrice د.ل',
                        style: GoogleFonts.cairo(
                          color: Colors.white30,
                          fontSize: 14,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(color: AppColors.borderLight),
                const SizedBox(height: 14),

                // Features list
                ...features.map(
                  (feat) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: accentColor,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            feat,
                            style: GoogleFonts.cairo(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Upgrade Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: isSubscribing
                        ? null
                        : () => _handleSubscribe(plan),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: btnBgColor,
                      foregroundColor: btnTextColor,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: isSubscribing
                        ? SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(color: btnTextColor, strokeWidth: 2),
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              context.tr('upgrade_now'),
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: btnTextColor,
                                height: 1.2,
                              ),
                              maxLines: 1,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),

          // Badge on Top Right
          if (badge != null && badge.toString().isNotEmpty)
            Positioned(
              top: -10,
              right: 18,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  badge.toString(),
                  style: GoogleFonts.cairo(
                    color: accentColor == const Color(0xFFFFD700)
                        ? Colors.black
                        : Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
