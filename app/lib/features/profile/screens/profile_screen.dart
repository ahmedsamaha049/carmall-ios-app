import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/session_service.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import '../../auth/screens/login_screen.dart';
import 'packages_screen.dart';
import 'wallet_screen.dart';
import 'my_ads_screen.dart';
import 'notifications_screen.dart';
import '../../auctions/screens/my_auctions_screen.dart';
import '../../ads/screens/favorites_screen.dart';
import '../../rentals/screens/my_rentals_screen.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/localization/app_translations.dart';
import '../../../core/widgets/app_cached_image.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _user;
  bool _twoFactorEnabled = true;
  bool _isLoading = true;
  int _adsCount = 0;
  int _auctionsCount = 0;
  double _walletBalance = 0.0;

  @override
  void initState() {
    super.initState();
    _loadUserSession();
  }

  Future<void> _loadUserSession() async {
    // 1. Load initial cached session
    final cachedUser = await SessionService.getUser();
    if (cachedUser != null && mounted) {
      _applyUserData(cachedUser);
    }

    // 2. Fetch fresh user data from MySQL Database via /api/user
    try {
      final token = await SessionService.getToken();
      if (token != null) {
        final response = await ApiClient.get('/user');
        if (response.statusCode == 200 && response.data['user'] != null) {
          final freshUser = Map<String, dynamic>.from(response.data['user']);
          await SessionService.updateUser(freshUser);
          if (mounted) {
            _applyUserData(freshUser);
          }
        }
      }
    } catch (_) {
      // Keep cached session if offline
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _applyUserData(Map<String, dynamic> u) {
    setState(() {
      _user = u;
      _twoFactorEnabled = u['two_factor_enabled'] == true || u['two_factor_enabled'] == 1;
      _adsCount = int.tryParse((u['vehicles_count'] ?? 0).toString()) ?? 0;
      _auctionsCount = int.tryParse((u['auctions_count'] ?? 0).toString()) ?? 0;
      final w = u['wallet'];
      if (w != null && (w['available_balance'] != null || w['balance'] != null)) {
        _walletBalance = double.tryParse((w['available_balance'] ?? w['balance']).toString()) ?? 0.0;
      } else {
        _walletBalance = 0.0;
      }
    });
  }

  Future<void> _toggle2FA(bool value) async {
    setState(() => _twoFactorEnabled = value);

    try {
      final token = await SessionService.getToken();
      if (token != null) {
        await ApiClient.post('/2fa/toggle');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _twoFactorEnabled = !value);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
        );
      }
      return;
    }

    if (_user != null) {
      _user!['two_factor_enabled'] = value;
      await SessionService.updateUser(_user!);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(value
              ? 'تم تفعيل التحقق بخطوتين (2FA) بنجاح لتعزيز أمان الحساب'
              : 'تم تعطيل التحقق بخطوتين'),
          backgroundColor: value ? Colors.green : Colors.orange,
        ),
      );
    }
  }

  void _showEditProfileDialog() {
    final nameController = TextEditingController(text: _user?['name'] ?? '');
    final phoneController = TextEditingController(text: _user?['phone'] ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderLight, width: 1.0),
        ),
        title: const Text('تعديل الملف الشخصي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'الاسم الكامل',
                prefixIcon: Icon(Icons.person_outline, color: AppColors.accent),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'رقم الهاتف',
                prefixIcon: Icon(Icons.phone_outlined, color: AppColors.accent),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameController.text.trim();
              final newPhone = phoneController.text.trim();
              if (newName.isNotEmpty) {
                Navigator.pop(ctx);
                setState(() {
                  _user?['name'] = newName;
                  _user?['phone'] = newPhone;
                });

                // Update in MySQL DB via API
                try {
                  final token = await SessionService.getToken();
                  if (token != null) {
                    await ApiClient.post('/profile', data: {
                      'name': newName,
                      'phone': newPhone,
                    });
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
                    );
                  }
                  return;
                }

                if (_user != null) {
                  await SessionService.updateUser(_user!);
                }

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم تحديث البيانات في قاعدة البيانات بنجاح!'), backgroundColor: Colors.green),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text('حفظ التعديلات', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadAvatarFile({required bool fromCamera}) async {
    final file = await AppHelpers.pickSingleImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
    );
    if (file == null) return;

    try {
      final formData = FormData.fromMap({
        'avatar': await MultipartFile.fromFile(file.path, filename: file.name),
      });
      final res = await ApiClient.post('/user/avatar', data: formData);
      if (res.statusCode == 200) {
        final newAvatar = res.data['avatar'] ?? res.data['user']?['avatar'];
        if (newAvatar != null) {
          setState(() {
            _user?['avatar'] = newAvatar;
          });
          if (_user != null) {
            await SessionService.updateUser(_user!);
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم رفع وحفظ الصورة الشخصية بنجاح!'), backgroundColor: Colors.green),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _updateAvatar(String avatarUrl) async {
    try {
      final token = await SessionService.getToken();
      if (token != null) {
        final res = await ApiClient.post('/user/avatar', data: {'avatar_url': avatarUrl});
        if (res.statusCode == 200) {
          setState(() {
            _user?['avatar'] = res.data['avatar'] ?? avatarUrl;
          });
          if (_user != null) {
            await SessionService.updateUser(_user!);
          }
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تم تحديث الصورة الشخصية في قاعدة البيانات بنجاح!'), backgroundColor: Colors.green),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _showAvatarPickerSheet() {
    final customUrlController = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('تغيير الصورة الشخصية', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white54),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text('اختر صورتك الحقيقية من الجهاز ليتم عرضها في ملفك الشخصي والمزادات:', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _uploadAvatarFile(fromCamera: false);
                    },
                    icon: const Icon(Icons.photo_library_rounded, color: Colors.white),
                    label: const Text('من المعرض', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _uploadAvatarFile(fromCamera: true);
                    },
                    icon: const Icon(Icons.camera_alt_rounded, color: Colors.white),
                    label: const Text('التقاط صورة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.borderLight),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: customUrlController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'أو أدخل رابط صورة مباشر (URL)',
                hintText: 'https://example.com/my-photo.jpg',
                prefixIcon: const Icon(Icons.link, color: AppColors.accent),
                filled: true,
                fillColor: AppColors.surfaceDark,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  final text = customUrlController.text.trim();
                  if (text.startsWith('http')) {
                    Navigator.pop(ctx);
                    _updateAvatar(text);
                  }
                },
                icon: const Icon(Icons.check, color: Colors.white),
                label: const Text('حفظ رابط الصورة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.surfaceLight,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    ).then((_) => customUrlController.dispose());
  }

  void _showChangePasswordDialog() {
    final currentPasswordController = TextEditingController();
    final passwordController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderLight, width: 1.0),
        ),
        title: const Text('تغيير كلمة المرور', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('أدخل كلمة المرور الحالية والجديدة (6 خانات على الأقل):', style: TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 12),
            TextField(
              controller: currentPasswordController,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'كلمة المرور الحالية',
                prefixIcon: Icon(Icons.lock_open_outlined, color: AppColors.accent),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passwordController,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'كلمة المرور الجديدة',
                prefixIcon: Icon(Icons.lock_outline, color: AppColors.accent),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () async {
              final currPass = currentPasswordController.text.trim();
              final newPass = passwordController.text.trim();
              if (currPass.isNotEmpty && newPass.length >= 6) {
                Navigator.pop(ctx);
                try {
                  final token = await SessionService.getToken();
                  if (token != null) {
                    await ApiClient.post('/profile', data: {
                      'current_password': currPass,
                      'password': newPass,
                    });
                  }
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم تحديث كلمة المرور بنجاح'), backgroundColor: Colors.green),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
                    );
                  }
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('يرجى إدخال كلمة المرور الحالية وكلمة مرور جديدة من 6 أحرف على الأقل'), backgroundColor: Colors.orange),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text('تأكيد الحفظ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    ).then((_) {
      currentPasswordController.dispose();
      passwordController.dispose();
    });
  }

  void _showSupportModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
              'الدعم الفني وخدمة العملاء 24/7',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'فريق Carmall جاهز للرد على استفساراتك ومساعدتك على مدار الساعة',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 20),
            _buildSupportTile(
              icon: Icons.chat_bubble_outline_rounded,
              color: Colors.greenAccent,
              title: 'محادثة مباشرة عبر واتساب',
              subtitle: SettingsService.supportPhoneNotifier.value,
              onTap: () {
                Navigator.pop(ctx);
                AppHelpers.openWhatsApp(context, SettingsService.supportWhatsappNotifier.value, message: 'مرحباً فريق دعم كار مول', requireLogin: false);
              },
            ),
            const SizedBox(height: 10),
            _buildSupportTile(
              icon: Icons.phone_in_talk_outlined,
              color: AppColors.accent,
              title: 'الاتصال بالخط الساخن المباشر',
              subtitle: SettingsService.supportPhoneNotifier.value,
              onTap: () {
                Navigator.pop(ctx);
                AppHelpers.callPhone(context, SettingsService.supportPhoneNotifier.value, requireLogin: false);
              },
            ),
            const SizedBox(height: 10),
            _buildSupportTile(
              icon: Icons.help_outline_rounded,
              color: Colors.blueAccent,
              title: 'الأسئلة الشائعة وشروط المزادات',
              subtitle: 'كيفية سداد التأمين وقواعد المزايدة',
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('دليل الاستخدام متاح في قائمة الإعدادات.')),
                );
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showCountryDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                  'اختيار الدولة والعملة',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: SettingsService.availableCountries.length,
                    separatorBuilder: (ctx, idx) => const Divider(color: AppColors.borderLight),
                    itemBuilder: (context, index) {
                      final c = SettingsService.availableCountries[index];
                      final isSelected = SettingsService.countryNotifier.value['code'] == c['code'];
                      return ListTile(
                        leading: Text(c['flag'] ?? '', style: const TextStyle(fontSize: 26)),
                        title: Text(
                          c['name_ar'] ?? '',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          'العملة: ${c['currency_ar']} (${c['currency_en']})',
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle_rounded, color: AppColors.accent)
                            : null,
                        onTap: () {
                          SettingsService.setCountry(c);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('تم ضبط الدولة إلى ${c['name_ar']} (${c['currency_ar']})'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLanguageDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final currentLang = SettingsService.localeNotifier.value.languageCode;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                  'تغيير لغة التطبيق / App Language',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: const Text('🇸🇦', style: TextStyle(fontSize: 24)),
                  title: const Text('العربية (Arabic)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  trailing: currentLang == 'ar'
                      ? const Icon(Icons.check_circle_rounded, color: AppColors.accent)
                      : null,
                  onTap: () {
                    SettingsService.setLanguage('ar');
                    Navigator.pop(ctx);
                  },
                ),
                const Divider(color: AppColors.borderLight),
                ListTile(
                  leading: const Text('🇺🇸', style: TextStyle(fontSize: 24)),
                  title: const Text('English (الإنجليزية)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  trailing: currentLang == 'en'
                      ? const Icon(Icons.check_circle_rounded, color: AppColors.accent)
                      : null,
                  onTap: () {
                    SettingsService.setLanguage('en');
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSupportTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight, width: 1.0),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white30, size: 14),
        onTap: onTap,
      ),
    );
  }

  void _showAdminPanelInfo() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderLight, width: 1.0),
        ),
        title: const Row(
          children: [
            Icon(Icons.dashboard_rounded, color: AppColors.accent),
            SizedBox(width: 8),
            Text('لوحة التحكم الإدارية', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('يمكنك إدارة المعرض وإعلاناتك ومزاداتك عبر متصفح الويب من الرابط:', style: TextStyle(color: Colors.white70, fontSize: 13)),
            SizedBox(height: 10),
            SelectableText(
              'http://carmall.test/backend/public/admin',
              style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 13),
            ),
            SizedBox(height: 10),
            Text('أو محلياً عبر:', style: TextStyle(color: Colors.white54, fontSize: 12)),
            SelectableText('http://127.0.0.1:8000/admin', style: TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text('إغلاق', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderLight, width: 1.0),
        ),
        title: const Text('تسجيل الخروج', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text('هل أنت متأكد من رغبتك في تسجيل الخروج من التطبيق؟', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final token = await SessionService.getToken();
                if (token != null) {
                  await ApiClient.post('/logout');
                }
              } catch (_) {}

              await SessionService.clearSession();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('تأكيد الخروج', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _handleDeleteAccount() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Colors.redAccent, width: 1.0),
        ),
        title: const Text('حذف الحساب نهائياً', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
        content: const Text(
          'تحذير: سيؤدي حذف الحساب إلى مسح بياناتك الشخصية وصورتك ومفضلتك نهائياً من النظام ولا يمكن التراجع عن هذا الإجراء.',
          style: TextStyle(color: Colors.white70, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('تراجع', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final res = await ApiClient.delete('/user');
                if (res.statusCode == 200) {
                  await SessionService.clearSession();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم حذف حسابك بنجاح'), backgroundColor: Colors.green),
                    );
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('نعم، احذف حسابي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundDark,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    if (_user == null) {
      return Scaffold(
        backgroundColor: AppColors.backgroundDark,
        appBar: AppBar(
          title: Text(context.tr('my_account'), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: const Icon(Icons.person_outline_rounded, size: 54, color: AppColors.accent),
                ),
                const SizedBox(height: 18),
                const Text(
                  'أنت تتصفح كزائر حالياً',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'قم بتسجيل الدخول أو إنشاء حساب مجاني لنشر إعلاناتك، المشاركة في المزادات الحية، وإدارة محفظتك.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.5),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.login_rounded, color: Colors.white),
                    label: const Text(
                      'تسجيل الدخول / إنشاء حساب',
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isShowroom = _user?['account_type'] == 'showroom';
    final isAdmin = _user?['account_type'] == 'admin';
    final name = _user?['name'] ?? 'مستخدم كار مول';
    final email = _user?['email'] ?? '';
    final phone = _user?['phone'] ?? '';

    return ValueListenableBuilder<Locale>(
      valueListenable: SettingsService.localeNotifier,
      builder: (context, currentLocale, _) {
        return Scaffold(
          backgroundColor: AppColors.backgroundDark,
          appBar: AppBar(
            title: Text(context.tr('my_account'), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.notifications_none_rounded, color: Colors.white),
                tooltip: context.tr('notifications'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NotificationsScreen()),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: AppColors.accent),
                tooltip: 'تعديل',
                onPressed: _showEditProfileDialog,
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profile Header Card (Flat & Bordered)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.borderLight, width: 1.0),
                  ),
                  child: Column(
                    children: [
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Container(
                            width: 86,
                            height: 86,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.surfaceLight,
                              border: Border.all(color: AppColors.accent, width: 2.0),
                            ),
                            child: ClipOval(
                              child: (_user?['avatar'] != null && _user!['avatar'].toString().isNotEmpty)
                                  ? AppCachedImage(
                                      imageUrl: _user!['avatar'],
                                      fit: BoxFit.cover,
                                      errorWidget: Center(
                                        child: Text(
                                          name.isNotEmpty ? name[0] : 'U',
                                          style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: AppColors.accent),
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: Text(
                                        name.isNotEmpty ? name[0] : 'U',
                                        style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: AppColors.accent),
                                      ),
                                    ),
                            ),
                          ),
                          GestureDetector(
                            onTap: _showAvatarPickerSheet,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                              child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        name,
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 3),
                      if (email.isNotEmpty)
                        Text(
                          email,
                          style: const TextStyle(color: Colors.white60, fontSize: 12.5),
                        ),
                      if (phone.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          phone,
                          style: const TextStyle(color: Colors.white38, fontSize: 12),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color: isShowroom
                              ? AppColors.accent.withOpacity(0.18)
                              : (isAdmin ? Colors.purpleAccent.withOpacity(0.18) : Colors.teal.withOpacity(0.18)),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isShowroom ? AppColors.accent : (isAdmin ? Colors.purpleAccent : Colors.tealAccent),
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isAdmin ? Icons.shield_rounded : (isShowroom ? Icons.storefront_rounded : Icons.person_rounded),
                              size: 14,
                              color: isShowroom ? AppColors.accent : (isAdmin ? Colors.purpleAccent : Colors.tealAccent),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isAdmin
                                  ? 'Admin'
                                  : (isShowroom ? context.tr('verified_showroom_account') : context.tr('verified_personal_account')),
                              style: TextStyle(
                                color: isShowroom ? AppColors.accent : (isAdmin ? Colors.purpleAccent : Colors.tealAccent),
                                fontWeight: FontWeight.bold,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Interactive Quick Stats Row (Now Clickable!)
                Row(
                  children: [
                    _buildStatBox(
                      label: context.tr('my_ads'),
                      value: '$_adsCount',
                      icon: Icons.directions_car_filled_rounded,
                      color: AppColors.accent,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const MyAdsScreen()),
                        );
                      },
                    ),
                    const SizedBox(width: 10),
                    _buildStatBox(
                      label: context.tr('my_auctions'),
                      value: '$_auctionsCount',
                      icon: Icons.gavel_rounded,
                      color: const Color(0xFFFF453A),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const MyAuctionsScreen()),
                        );
                      },
                    ),
                    const SizedBox(width: 10),
                    _buildStatBox(
                      label: context.tr('wallet'),
                      value: '${_walletBalance.toStringAsFixed(0)} ${context.tr('currency')}',
                      icon: Icons.account_balance_wallet_rounded,
                      color: Colors.greenAccent,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => WalletScreen(initialBalance: _walletBalance),
                          ),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Subscription Section
                if (isShowroom || isAdmin) ...[
                  Text(context.tr('upgrade_packages'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.amber.withOpacity(0.35), width: 1.0),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 24),
                                const SizedBox(width: 8),
                                Text(context.tr('showroom_packages_desc'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: Colors.white)),
                              ],
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const PackagesScreen()),
                                );
                              },
                              child: Text(context.tr('view_packages'), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 12.5)),
                            ),
                          ],
                        ),
                        const Divider(color: AppColors.borderLight),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('لوحة تحكم Filament الإدارية', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                            GestureDetector(
                              onTap: _showAdminPanelInfo,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.accent, width: 0.8),
                                ),
                                child: const Text('فتح الإدارة ↗', style: TextStyle(color: AppColors.accent, fontSize: 11, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ] else ...[
                  // Individual Subscription Card
                  Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E293B), Color(0xFF131822)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.accent.withOpacity(0.3), width: 1.0),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.star_rounded, color: AppColors.accent, size: 24),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.tr('upgrade_packages'),
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      context.tr('individual_packages_desc'),
                                      style: const TextStyle(color: Colors.white54, fontSize: 11.5),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const PackagesScreen()),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: Text(
                            context.tr('view_packages'),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // General Preferences (Country, Language, Dark Theme, Favorites)
                Text(context.tr('preferences_and_appearance'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderLight, width: 1.0),
                  ),
                  child: Column(
                    children: [
                      // Country Tile
                      ValueListenableBuilder<Map<String, dynamic>>(
                        valueListenable: SettingsService.countryNotifier,
                        builder: (context, country, _) {
                          return ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.blueAccent.withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.public_rounded, color: Colors.blueAccent, size: 20),
                            ),
                            title: Text(context.tr('country_and_currency'), style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold)),
                            subtitle: Text(
                              '${country['flag'] ?? '🇱🇾'} ${country['name_ar'] ?? 'ليبيا'} (${country['currency_ar'] ?? 'د.ل'})',
                              style: const TextStyle(color: Colors.white54, fontSize: 11.5),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white30, size: 14),
                            onTap: _showCountryDialog,
                          );
                        },
                      ),
                      const Divider(color: AppColors.borderLight),

                      // Language Tile
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.tealAccent.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.language_rounded, color: Colors.tealAccent, size: 20),
                        ),
                        title: Text(context.tr('app_language'), style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          currentLocale.languageCode == 'ar' ? 'العربية (Arabic)' : 'English (الإنجليزية)',
                          style: const TextStyle(color: Colors.white54, fontSize: 11.5),
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white30, size: 14),
                        onTap: _showLanguageDialog,
                      ),
                      const Divider(color: AppColors.borderLight),

                      // Dark Mode Switch Tile
                      ValueListenableBuilder<ThemeMode>(
                        valueListenable: SettingsService.themeModeNotifier,
                        builder: (context, themeMode, _) {
                          final isDark = themeMode == ThemeMode.dark;
                          return ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.amberAccent.withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                                color: Colors.amberAccent,
                                size: 20,
                              ),
                            ),
                            title: Text(context.tr('dark_mode'), style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold)),
                            subtitle: Text(
                              isDark ? context.tr('enabled') : context.tr('disabled'),
                              style: const TextStyle(color: Colors.white54, fontSize: 11.5),
                            ),
                            trailing: Switch(
                              value: isDark,
                              onChanged: (_) => SettingsService.toggleTheme(),
                              activeColor: AppColors.accent,
                            ),
                          );
                        },
                      ),
                      const Divider(color: AppColors.borderLight),

                      // Saved Favorites Tile
                      _buildOptionTile(
                        icon: Icons.favorite_rounded,
                        title: context.tr('favorites'),
                        color: Colors.redAccent,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const FavoritesScreen()),
                          );
                        },
                      ),
                      const Divider(color: AppColors.borderLight),
                      _buildOptionTile(
                        icon: Icons.car_rental_rounded,
                        title: 'حجوزات الإيجار الخاصة بي',
                        color: const Color(0xFF30D158),
                        onTap: () async {
                          final ok = await AppHelpers.requireAuth(context, actionName: 'عرض حجوزات الإيجار');
                          if (!ok || !context.mounted) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const MyRentalsScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 20),

            // Security & Settings Section (Flat & Bordered)
            const Text('الأمان وإعدادات الحساب', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderLight, width: 1.0),
              ),
              child: Column(
                children: [
                  _buildOptionTile(
                    icon: Icons.lock_outline_rounded,
                    title: 'تغيير كلمة المرور',
                    onTap: _showChangePasswordDialog,
                  ),
                  const Divider(color: AppColors.borderLight),
                  _buildOptionTile(
                    icon: Icons.music_note_rounded,
                    title: 'نغمة الإشعارات والتنبيهات',
                    onTap: _showNotificationSoundSheet,
                  ),
                  if (_user?['account_type'] == 'showroom' || _user?['account_type'] == 'admin') ...[
                    const Divider(color: AppColors.borderLight),
                    _buildOptionTile(
                      icon: Icons.storefront_rounded,
                      title: 'إدارة المعرض وشعار المعرض',
                      onTap: _showManageShowroomSheet,
                    ),
                  ],
                  const Divider(color: AppColors.borderLight),
                  _buildOptionTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'مركز الإشعارات والتنبيهات',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const NotificationsScreen()),
                      );
                    },
                  ),
                  const Divider(color: AppColors.borderLight),
                  _buildOptionTile(
                    icon: Icons.support_agent_rounded,
                    title: 'الدعم الفني والمساعدة 24/7',
                    onTap: _showSupportModal,
                  ),
                  const Divider(color: AppColors.borderLight),
                  _buildOptionTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'سياسة الخصوصية',
                    onTap: () => AppHelpers.openWebUrl(context, 'https://carmall.online/privacy-policy'),
                  ),
                  const Divider(color: AppColors.borderLight),
                  _buildOptionTile(
                    icon: Icons.description_outlined,
                    title: 'شروط الاستخدام',
                    onTap: () => AppHelpers.openWebUrl(context, 'https://carmall.online/terms'),
                  ),
                  const Divider(color: AppColors.borderLight),
                  _buildOptionTile(
                    icon: Icons.child_care_rounded,
                    title: 'معايير سلامة الأطفال',
                    onTap: () => AppHelpers.openWebUrl(context, 'https://carmall.online/child-safety'),
                  ),
                  const Divider(color: AppColors.borderLight),
                  _buildOptionTile(
                    icon: Icons.delete_forever_rounded,
                    title: 'حذف الحساب نهائياً',
                    color: Colors.redAccent,
                    onTap: _handleDeleteAccount,
                  ),
                  const Divider(color: AppColors.borderLight),
                  _buildOptionTile(
                    icon: Icons.logout_rounded,
                    title: 'تسجيل الخروج',
                    color: Colors.redAccent,
                    onTap: _handleLogout,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
      },
    );
  }

  Widget _buildStatBox({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    Color color = AppColors.accent,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceDark,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderLight, width: 1.0),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showNotificationSoundSheet() {
    const sounds = [
      {'key': 'notification_chime', 'label': 'نغمة رنين فاخرة (Chime)'},
      {'key': 'auction_bell', 'label': 'جرس انطلاق المزاد (Auction Bell)'},
      {'key': 'cash_register', 'label': 'صوت سداد تأمين (Cash)'},
      {'key': 'alert_horn', 'label': 'بوق تنبيهي سريع (Horn)'},
      {'key': 'carmall_alert', 'label': 'نغمة كار مول الأساسية'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ValueListenableBuilder<String>(
          valueListenable: SettingsService.notificationSoundNotifier,
          builder: (_, current, __) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'اختيار نغمة الإشعارات والتنبيهات',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                ...sounds.map((s) {
                  final selected = current == s['key'];
                  return ListTile(
                    leading: Icon(
                      selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      color: selected ? AppColors.accent : Colors.white54,
                    ),
                    title: Text(s['label']!, style: const TextStyle(color: Colors.white, fontSize: 14)),
                    trailing: IconButton(
                      icon: const Icon(Icons.play_circle_outline_rounded, color: AppColors.accent),
                      onPressed: () => PushNotificationService.previewSound(s['key']!),
                    ),
                    onTap: () async {
                      await PushNotificationService.previewSound(s['key']!);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('تم تعيين نغمة الإشعارات: ${s['label']}'), backgroundColor: Colors.green[700]),
                        );
                      }
                    },
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showManageShowroomSheet() async {
    Map<String, dynamic>? showroom;
    try {
      final res = await ApiClient.get('/my-showroom');
      if (res.statusCode == 200 && res.data['data'] is Map) {
        showroom = Map<String, dynamic>.from(res.data['data'] as Map);
      }
    } catch (_) {}

    if (!mounted) return;
    final nameCtrl = TextEditingController(text: showroom?['name']?.toString() ?? _user?['name']?.toString() ?? '');
    final descCtrl = TextEditingController(text: showroom?['description']?.toString() ?? '');
    String currentLogo = AppHelpers.resolveMediaUrl(showroom?['logo_url'] ?? showroom?['logo']);
    XFile? pickedLogo;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'إدارة المعرض وشعار المعرض',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                Center(
                  child: GestureDetector(
                    onTap: () async {
                      final f = await AppHelpers.pickSingleImage(source: ImageSource.gallery);
                      if (f != null) {
                        setSheetState(() => pickedLogo = f);
                      }
                    },
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 90,
                          height: 90,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.surfaceDark,
                            border: Border.all(color: AppColors.accent, width: 2),
                          ),
                          child: ClipOval(
                            child: pickedLogo != null
                                ? const Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 42)
                                : (currentLogo.isNotEmpty
                                    ? AppCachedImage(imageUrl: currentLogo, width: 90, height: 90, fit: BoxFit.cover)
                                    : const Icon(Icons.storefront_rounded, color: AppColors.accent, size: 40)),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                          child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 15),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'اسم المعرض', labelStyle: TextStyle(color: Colors.white70)),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'نبذة عن المعرض', labelStyle: TextStyle(color: Colors.white70)),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            final map = <String, dynamic>{
                              'name': nameCtrl.text.trim(),
                              'description': descCtrl.text.trim(),
                            };
                            if (pickedLogo != null) {
                              map['logo'] = await MultipartFile.fromFile(pickedLogo!.path, filename: pickedLogo!.name);
                            }
                            final res = await ApiClient.post('/my-showroom', data: FormData.fromMap(map));
                            if (res.statusCode == 200 && mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('تم تحديث بيانات وشعار المعرض بنجاح!'), backgroundColor: Colors.green),
                              );
                            }
                          } catch (e) {
                            setSheetState(() => saving = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: saving
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('حفظ بيانات وشعار المعرض', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = Colors.white,
  }) {
    return ListTile(
      leading: Icon(icon, color: color, size: 21),
      title: Text(title, style: TextStyle(color: color, fontSize: 13.5)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Colors.white30),
      onTap: onTap,
    );
  }
}
