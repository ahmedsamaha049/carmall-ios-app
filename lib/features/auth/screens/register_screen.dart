import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/utils/app_helpers.dart';
import 'package:url_launcher/url_launcher.dart';
import 'onboarding_stepper_screen.dart';
import 'package:dio/dio.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _currentStep = 0;

  // Step 1: نوع الحساب والاسم والبريد
  String _accountType = 'user'; // 'user' or 'showroom'
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  // Step 2: رقم الهاتف والتحقق
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  // Step 3: كلمة المرور
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _agreeTerms = true;

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال رقم هاتف صحيح أولاً')),
      );
      return;
    }
    try {
      final res = await ApiClient.post('/otp/send', data: {
        'phone': phone,
        'purpose': 'register',
      });
      final demoCode = res.data['demo_code']?.toString();
      if (demoCode != null && mounted) {
        setState(() => _otpController.text = demoCode);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(demoCode != null ? 'تم إرسال رمز التحقق: $demoCode' : 'تم إرسال رمز التحقق إلى هاتفك'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      _showError(AppHelpers.extractErrorMessage(e, 'تعذر إرسال رمز التحقق'));
    }
  }

  bool _validateCurrentStep() {
    if (_currentStep == 0) {
      if (_nameController.text.trim().isEmpty) {
        _showError('يرجى إدخال الاسم الكامل');
        return false;
      }
      if (!_emailController.text.contains('@')) {
        _showError('يرجى إدخال بريد إلكتروني صالح');
        return false;
      }
    } else if (_currentStep == 1) {
      if (_phoneController.text.trim().length < 8) {
        _showError('يرجى إدخال رقم هاتف صحيح');
        return false;
      }
      if (_otpController.text.trim().length < 4) {
        _showError('يرجى إدخال رمز التحقق المرسل إليك');
        return false;
      }
    } else if (_currentStep == 2) {
      if (_passwordController.text.length < 6) {
        _showError('كلمة المرور يجب ألا تقل عن 6 خانات');
        return false;
      }
      if (_passwordController.text != _confirmPasswordController.text) {
        _showError('كلمة المرور غير متطابقة');
        return false;
      }
      if (!_agreeTerms) {
        _showError('يرجى الموافقة على الشروط والأحكام');
        return false;
      }
    }
    return true;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  void _submitRegistration() async {
    if (!_validateCurrentStep()) return;

    setState(() => _isLoading = true);

    try {
      final response = await ApiClient.post('/register', data: {
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'password': _passwordController.text,
        'account_type': _accountType,
      });

      final data = response.data;

      if (data['access_token'] != null) {
        await SessionService.saveSession(
          token: data['access_token'],
          user: data['user'],
          rememberMe: true,
        );
        await PushNotificationService.syncTokenWithBackend();

        if (mounted) {
          setState(() => _isLoading = false);
          _showSuccessAndNavigate(data['redirect'] ?? '/home', data['user']);
        }
      }
    } on DioException catch (e) {
      setState(() => _isLoading = false);
      String msg = 'حدث خطأ أثناء التسجيل، تأكد من عدم تكرار البريد أو الهاتف';
      if (e.response != null && e.response?.data != null) {
        msg = e.response?.data['message'] ?? msg;
      }
      _showError(msg);
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('حدث خطأ: $e');
    }
  }

  void _showSuccessAndNavigate(String redirect, [Map<String, dynamic>? user]) {
    final isShowroom = _accountType == 'showroom';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E232E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Icon(Icons.check_circle, color: Colors.greenAccent, size: 60),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'تم إنشاء الحساب بنجاح',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              isShowroom
                  ? 'بصفتك صاحب معرض، تم تفعيل حسابك! سننتقل الآن لخطوات الإعداد السريعة لتخصيص ملفك الشخصي.'
                  : 'أهلاً بك في منصة Car Mall! سننتقل الآن لخطوات الإعداد السريعة لتخصيص ملفك الشخصي.',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => OnboardingStepperScreen(initialUser: user)),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text(
              'متابعة الإعداد السريع >',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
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
        title: const Text('تسجيل حساب جديد (Stepper)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(primary: AppColors.accent),
          ),
          child: Stepper(
            type: StepperType.horizontal,
            currentStep: _currentStep,
            elevation: 0,
            controlsBuilder: (context, details) {
              return Padding(
                padding: const EdgeInsets.only(top: 24.0),
                child: Row(
                  children: [
                    if (_currentStep > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _currentStep -= 1),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.white24),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('السابق', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    if (_currentStep > 0) const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                if (_currentStep < 2) {
                                  if (_validateCurrentStep()) {
                                    setState(() => _currentStep += 1);
                                  }
                                } else {
                                  _submitRegistration();
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _isLoading
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text(
                                _currentStep == 2 ? 'إنهاء التسجيل والدخول' : 'التالي',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ],
                ),
              );
            },
            steps: [
              // Step 1: نوع الحساب والاسم
              Step(
                title: const Text('البيانات', style: TextStyle(fontSize: 12)),
                isActive: _currentStep >= 0,
                state: _currentStep > 0 ? StepState.complete : StepState.indexed,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('اختر نوع الحساب:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _accountType = 'user'),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _accountType == 'user' ? AppColors.accent.withOpacity(0.2) : const Color(0xFF1E232E),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: _accountType == 'user' ? AppColors.accent : Colors.white12,
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(Icons.person, color: _accountType == 'user' ? AppColors.accent : Colors.white54, size: 32),
                                  const SizedBox(height: 8),
                                  const Text('مستخدم فردي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  const Text('للبيع والشراء والمزايدة', style: TextStyle(color: Colors.white54, fontSize: 11)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _accountType = 'showroom'),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _accountType == 'showroom' ? AppColors.accent.withOpacity(0.2) : const Color(0xFF1E232E),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: _accountType == 'showroom' ? AppColors.accent : Colors.white12,
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(Icons.storefront, color: _accountType == 'showroom' ? AppColors.accent : Colors.white54, size: 32),
                                  const SizedBox(height: 8),
                                  const Text('معرض سيارات', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  const Text('لوحة تحكم + أسطول', style: TextStyle(color: Colors.white54, fontSize: 11)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _nameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF1E232E),
                        labelText: _accountType == 'showroom' ? 'اسم المعرض أو الشركة' : 'الاسم الكامل',
                        prefixIcon: const Icon(Icons.badge_outlined, color: AppColors.accent),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      style: const TextStyle(color: Colors.white),
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF1E232E),
                        labelText: 'البريد الإلكتروني',
                        prefixIcon: const Icon(Icons.email_outlined, color: AppColors.accent),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),

              // Step 2: رقم الهاتف والتحقق
              Step(
                title: const Text('الهاتف', style: TextStyle(fontSize: 12)),
                isActive: _currentStep >= 1,
                state: _currentStep > 1 ? StepState.complete : StepState.indexed,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('التحقق من رقم الهاتف:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _phoneController,
                            style: const TextStyle(color: Colors.white),
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: const Color(0xFF1E232E),
                              labelText: 'رقم الهاتف',
                              hintText: '091xxxxxxx',
                              prefixIcon: const Icon(Icons.phone_outlined, color: AppColors.accent),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _sendOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('إرسال OTP', style: TextStyle(color: Colors.white, fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _otpController,
                      style: const TextStyle(color: Colors.white, fontSize: 18, letterSpacing: 4),
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF1E232E),
                        labelText: 'رمز التحقق (SMS OTP)',
                        hintText: '5544',
                        prefixIcon: const Icon(Icons.verified_user_outlined, color: Colors.greenAccent),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('للتحقق السريع في بيئة التطوير استخدم الرمز: 5544', style: TextStyle(color: Colors.greenAccent, fontSize: 12)),
                  ],
                ),
              ),

              // Step 3: كلمة المرور والإنهاء
              Step(
                title: const Text('الأمان', style: TextStyle(fontSize: 12)),
                isActive: _currentStep >= 2,
                state: StepState.indexed,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF1E232E),
                        labelText: 'كلمة المرور',
                        prefixIcon: const Icon(Icons.lock_outline, color: AppColors.accent),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.white54),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscurePassword,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF1E232E),
                        labelText: 'تأكيد كلمة المرور',
                        prefixIcon: const Icon(Icons.lock_outline, color: AppColors.accent),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Checkbox(
                          value: _agreeTerms,
                          activeColor: AppColors.accent,
                          onChanged: (val) => setState(() => _agreeTerms = val ?? true),
                        ),
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text(
                                'أوافق على ',
                                style: TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                              GestureDetector(
                                onTap: () => launchUrl(
                                  Uri.parse('https://carmall.online/terms'),
                                  mode: LaunchMode.externalApplication,
                                ),
                                child: const Text(
                                  'الشروط والأحكام (EULA)',
                                  style: TextStyle(
                                    color: AppColors.accent,
                                    fontSize: 12,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                              const Text(
                                ' و',
                                style: TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                              GestureDetector(
                                onTap: () => launchUrl(
                                  Uri.parse('https://carmall.online/privacy-policy'),
                                  mode: LaunchMode.externalApplication,
                                ),
                                child: const Text(
                                  'سياسة الخصوصية',
                                  style: TextStyle(
                                    color: AppColors.accent,
                                    fontSize: 12,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
