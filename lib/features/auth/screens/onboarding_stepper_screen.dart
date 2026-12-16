import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/session_service.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/app_cached_image.dart';

/// شاشة إعداد الحساب الترحيبية بأسلوب Stepper تظهر لأول مرة فقط بعد التسجيل الجديد أو تسجيل الدخول عبر Google
class OnboardingStepperScreen extends StatefulWidget {
  final Map<String, dynamic>? initialUser;
  const OnboardingStepperScreen({super.key, this.initialUser});

  @override
  State<OnboardingStepperScreen> createState() => _OnboardingStepperScreenState();
}

class _OnboardingStepperScreenState extends State<OnboardingStepperScreen> {
  int _currentStep = 0;
  bool _isLoading = false;

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _customAvatarController;

  String? _selectedAvatarUrl;
  String? _pickedAvatarPath;
  bool _twoFactorEnabled = true;

  final List<String> _presetAvatars = [
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=300',
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=300',
    'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=300',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=300',
    'https://images.unsplash.com/photo-1522075469751-3a6694fb2f61?w=300',
    'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=300',
    'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=300',
    'https://images.unsplash.com/photo-1560250097-0b93528c311a?w=300',
  ];

  @override
  void initState() {
    super.initState();
    final user = widget.initialUser ?? {};
    _nameController = TextEditingController(text: user['name']?.toString() ?? '');
    _phoneController = TextEditingController(text: user['phone']?.toString() ?? '');
    _customAvatarController = TextEditingController();
    _selectedAvatarUrl = user['avatar']?.toString().isNotEmpty == true ? user['avatar'] : _presetAvatars.first;
    _twoFactorEnabled = user['two_factor_enabled'] == true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _customAvatarController.dispose();
    super.dispose();
  }

  Future<void> _pickLocalAvatar(ImageSource source) async {
    final picked = await AppHelpers.pickSingleImage(source: source);
    if (picked != null && mounted) {
      setState(() {
        _pickedAvatarPath = picked.path;
      });
    }
  }

  Future<void> _completeOnboarding() async {
    setState(() => _isLoading = true);

    final avatarToSave = _customAvatarController.text.trim().startsWith('http')
        ? _customAvatarController.text.trim()
        : _selectedAvatarUrl;

    try {
      dynamic payload;
      if (_pickedAvatarPath != null) {
        payload = FormData.fromMap({
          'name': _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : 'مستخدم كار مول',
          'phone': _phoneController.text.trim(),
          'two_factor_enabled': _twoFactorEnabled ? 1 : 0,
          'avatar': await MultipartFile.fromFile(_pickedAvatarPath!),
        });
      } else {
        payload = {
          'name': _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : 'مستخدم كار مول',
          'phone': _phoneController.text.trim(),
          'two_factor_enabled': _twoFactorEnabled,
          if (avatarToSave != null) 'avatar_url': avatarToSave,
        };
      }

      final response = await ApiClient.post('/user/complete-onboarding', data: payload);

      if (response.statusCode == 200 && response.data['user'] != null) {
        final updatedUser = Map<String, dynamic>.from(response.data['user']);
        updatedUser['is_onboarded'] = true;
        await SessionService.updateUser(updatedUser);
      }

      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppHelpers.extractErrorMessage(e, 'تعذر حفظ بيانات الإعداد، يرجى المحاولة مرة أخرى')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'إعداد حسابك في كار مول',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Stepper Indicator Row
            _buildStepperHeader(),

            // Step Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: _buildCurrentStepContent(),
              ),
            ),

            // Bottom Buttons
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildStepperHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
      decoration: const BoxDecoration(
        color: Color(0xFF141824),
        border: Border(bottom: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildStepItem(0, 'البيانات', Icons.person_outline),
          _buildStepDivider(0),
          _buildStepItem(1, 'الصورة', Icons.camera_alt_outlined),
          _buildStepDivider(1),
          _buildStepItem(2, 'الأمان 2FA', Icons.security_rounded),
        ],
      ),
    );
  }

  Widget _buildStepItem(int stepIndex, String title, IconData icon) {
    final isActive = _currentStep == stepIndex;
    final isDone = _currentStep > stepIndex;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isDone
                ? Colors.green
                : (isActive ? AppColors.accent : const Color(0xFF1E2433)),
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive ? AppColors.accent : (isDone ? Colors.green : Colors.white24),
              width: 1.5,
            ),
          ),
          child: Icon(
            isDone ? Icons.check : icon,
            color: Colors.white,
            size: 18,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            color: isActive ? Colors.white : (isDone ? Colors.greenAccent : Colors.white54),
            fontSize: 11,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildStepDivider(int afterStep) {
    final isDone = _currentStep > afterStep;
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        color: isDone ? Colors.green : Colors.white12,
      ),
    );
  }

  Widget _buildCurrentStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStep1PersonalDetails();
      case 1:
        return _buildStep2ProfilePhoto();
      case 2:
        return _buildStep3TwoFactorAuth();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildStep1PersonalDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        const Text(
          'الخطوة 1: الاسم والبيانات الأساسية',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'يرجى تأكيد اسمك الكامل ورقم هاتفك ليظهر للمشترين والبائعين داخل المنصة والمزادات.',
          style: TextStyle(color: Colors.white60, fontSize: 13),
        ),
        const SizedBox(height: 24),

        TextField(
          controller: _nameController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: 'الاسم الكامل / اسم المعرض',
            prefixIcon: const Icon(Icons.badge_outlined, color: AppColors.accent),
            filled: true,
            fillColor: const Color(0xFF171B26),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 16),

        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: 'رقم الهاتف للتواصل (مثلاً: 0912345678)',
            prefixIcon: const Icon(Icons.phone_outlined, color: AppColors.accent),
            filled: true,
            fillColor: const Color(0xFF171B26),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2ProfilePhoto() {
    final currentAvatar = _customAvatarController.text.trim().startsWith('http')
        ? _customAvatarController.text.trim()
        : _selectedAvatarUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        const Text(
          'الخطوة 2: الصورة الشخصية',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'صورتك الشخصية ستظهر في إعلاناتك وغرفة المزاد وقائمة المزايدين المتصدرين.',
          style: TextStyle(color: Colors.white60, fontSize: 13),
        ),
        const SizedBox(height: 20),

        // Live Avatar Preview
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.accent, width: 2.5),
            ),
            child: ClipOval(
              child: _pickedAvatarPath != null
                  ? Image.file(File(_pickedAvatarPath!), fit: BoxFit.cover)
                  : (currentAvatar != null && currentAvatar.startsWith('http'))
                      ? AppCachedImage(imageUrl: currentAvatar, fit: BoxFit.cover)
                      : const Center(child: Icon(Icons.person, color: Colors.white54, size: 48)),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: () => _pickLocalAvatar(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_rounded, size: 18, color: Colors.white),
              label: const Text('من المعرض', style: TextStyle(color: Colors.white, fontSize: 12.5)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: () => _pickLocalAvatar(ImageSource.camera),
              icon: const Icon(Icons.camera_alt_rounded, size: 18, color: AppColors.accent),
              label: const Text('الكاميرا', style: TextStyle(color: AppColors.accent, fontSize: 12.5)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.accent),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        const Text('اختر من الصور المعتمدة السريعة:', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),

        SizedBox(
          height: 72,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _presetAvatars.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final url = _presetAvatars[i];
              final isSelected = _selectedAvatarUrl == url;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedAvatarUrl = url;
                    _customAvatarController.clear();
                  });
                },
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? AppColors.accent : Colors.white24,
                      width: isSelected ? 2.5 : 1,
                    ),
                  ),
                  child: ClipOval(
                    child: AppCachedImage(imageUrl: url, fit: BoxFit.cover),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),

        TextField(
          controller: _customAvatarController,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: 'أو رابط صورة خاص بك (URL)',
            hintText: 'https://...',
            prefixIcon: const Icon(Icons.link_rounded, color: AppColors.accent),
            filled: true,
            fillColor: const Color(0xFF171B26),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  Widget _buildStep3TwoFactorAuth() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        const Text(
          'الخطوة 3: حماية الحساب والمحفظة (2FA)',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'تأكيد الدخول بخطوتين يحمي رصيدك المالي في المحفظة ومشاركاتك بالمزادات الحية.',
          style: TextStyle(color: Colors.white60, fontSize: 13),
        ),
        const SizedBox(height: 24),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF171B26),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _twoFactorEnabled ? Colors.green.withOpacity(0.18) : Colors.white10,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _twoFactorEnabled ? Icons.verified_user_rounded : Icons.security_rounded,
                  color: _twoFactorEnabled ? Colors.greenAccent : Colors.white54,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'تأكيد الدخول بخطوتين (2FA)',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _twoFactorEnabled ? 'مفعّل: حماية قصوى بطلب كود التحقق' : 'معطل: الدخول المباشر بكلمة المرور',
                      style: TextStyle(
                        color: _twoFactorEnabled ? Colors.greenAccent : Colors.white54,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _twoFactorEnabled,
                activeColor: Colors.greenAccent,
                onChanged: (val) => setState(() => _twoFactorEnabled = val),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.amber.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.withOpacity(0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: Colors.amber, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'يمكنك دائماً تعديل إعدادات التحقق أو صورتك أو رقم هاتفك لاحقاً من صفحة ملفك الشخصي.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFF141824),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          if (_currentStep > 0) ...[
            OutlinedButton(
              onPressed: _isLoading ? null : () => setState(() => _currentStep--),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white24),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: const Text('السابق', style: TextStyle(color: Colors.white70)),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () {
                      if (_currentStep < 2) {
                        setState(() => _currentStep++);
                      } else {
                        _completeOnboarding();
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: _isLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(
                      _currentStep < 2 ? 'التالي >' : 'إكمال وبدء الاستخدام 🚀',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

