import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/widgets/main_scaffold.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/favorites_service.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/utils/app_helpers.dart';
import 'register_screen.dart';
import 'onboarding_stepper_screen.dart';
import 'package:dio/dio.dart';
import '../../../core/services/google_auth_service.dart';

enum LoginState { normal, loading, success }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = true;
  LoginState _loginState = LoginState.normal;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkExistingSession();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _checkExistingSession() async {
    final isLogged = await SessionService.isLoggedIn();
    final remembered = await SessionService.isRemembered();
    if (isLogged && remembered && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const MainScaffold()),
      );
    }
  }

  void _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loginState = LoginState.loading;
      _errorMessage = null;
    });

    try {
      final response = await ApiClient.post('/login', data: {
        'login': _emailController.text.trim(),
        'password': _passwordController.text,
        'remember_me': _rememberMe,
      });

      final data = response.data;

      // فحص إذا كان التحقق بخطوتين مطلوباً
      if (data['status'] == '2fa_required') {
        setState(() => _loginState = LoginState.normal);
        if (mounted) {
          _show2FADialog(data['demo_code']?.toString() ?? '', data['phone_masked'] ?? '');
        }
        return;
      }

      if (data['access_token'] != null) {
        await SessionService.saveSession(
          token: data['access_token'],
          user: data['user'],
          rememberMe: _rememberMe,
        );
        await FavoritesService.syncFromBackend();
        await PushNotificationService.syncTokenWithBackend();

        final user = data['user'];
        final bool isOnboarded = user != null && user['is_onboarded'] == true;

        if (mounted) {
          setState(() => _loginState = LoginState.success);
          await Future.delayed(const Duration(milliseconds: 700));
          if (mounted) {
            if (!isOnboarded) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => OnboardingStepperScreen(initialUser: user)),
              );
            } else {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const MainScaffold()),
              );
            }
          }
        }
      } else {
        throw Exception(data['message'] ?? 'فشل في الحصول على بيانات الجلسة');
      }
    } on DioException catch (e) {
      String msg = 'تعذر الاتصال بالخادم، يرجى المحاولة لاحقاً';
      if (e.response != null && e.response?.data != null) {
        msg = e.response?.data['message'] ?? msg;
      }
      setState(() {
        _loginState = LoginState.normal;
        _errorMessage = msg;
      });
      _showErrorSnackBar(msg);
    } catch (e) {
      setState(() {
        _loginState = LoginState.normal;
        _errorMessage = e.toString();
      });
      _showErrorSnackBar('حدث خطأ غير متوقع: $e');
    }
  }

  void _show2FADialog(String demoCode, String phoneMasked) {
    final codeController = TextEditingController(text: demoCode);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E232E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.security, color: AppColors.accent),
            SizedBox(width: 8),
            Text('التحقق بخطوتين (2FA)', style: TextStyle(color: Colors.white, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تم إرسال رمز التحقق إلى هاتفك ($phoneMasked)', style: const TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 16),
            TextField(
              controller: codeController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF151921),
                hintText: '000000',
                hintStyle: const TextStyle(color: Colors.white24),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            Text('رمز تجريبي للعرض السريع: $demoCode', style: const TextStyle(color: Colors.greenAccent, fontSize: 11)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              _verify2FA(codeController.text.trim());
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text('تأكيد الدخول', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _verify2FA(String code) async {
    setState(() => _loginState = LoginState.loading);
    try {
      final response = await ApiClient.post('/login', data: {
        'login': _emailController.text.trim(),
        'password': _passwordController.text,
        'two_factor_code': code,
        'remember_me': _rememberMe,
      });

      final data = response.data;
      if (data['access_token'] != null) {
        await SessionService.saveSession(
          token: data['access_token'],
          user: data['user'],
          rememberMe: _rememberMe,
        );
        await FavoritesService.syncFromBackend();
        await PushNotificationService.syncTokenWithBackend();

        if (mounted) {
          setState(() => _loginState = LoginState.success);
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const MainScaffold()),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loginState = LoginState.normal);
        _showErrorSnackBar(AppHelpers.extractErrorMessage(e, 'فشل التحقق من رمز 2FA'));
      }
    }
  }

  void _showForgotPasswordDialog() {
    final loginCtrl = TextEditingController(text: _emailController.text.trim());
    final otpCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    bool otpSent = false;
    bool busy = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: const Color(0xFF1E232E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('استعادة كلمة المرور', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: loginCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني أو رقم الهاتف',
                  labelStyle: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              if (otpSent) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: otpCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'رمز التحقق (OTP)',
                    labelStyle: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'كلمة المرور الجديدة',
                    labelStyle: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء', style: TextStyle(color: Colors.white54))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
              onPressed: busy
                  ? null
                  : () async {
                      setModalState(() => busy = true);
                      try {
                        if (!otpSent) {
                          final res = await ApiClient.post('/otp/send', data: {
                            'phone': loginCtrl.text.trim(),
                            'purpose': 'reset_password',
                          });
                          final demo = res.data['demo_code']?.toString();
                          if (demo != null) otpCtrl.text = demo;
                          setModalState(() {
                            otpSent = true;
                            busy = false;
                          });
                        } else {
                          await ApiClient.post('/reset-password', data: {
                            'login': loginCtrl.text.trim(),
                            'otp': otpCtrl.text.trim(),
                            'password': passCtrl.text,
                            'password_confirmation': passCtrl.text,
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم تغيير كلمة المرور بنجاح'), backgroundColor: Colors.green),
                            );
                          }
                        }
                      } catch (e) {
                        setModalState(() => busy = false);
                        _showErrorSnackBar(AppHelpers.extractErrorMessage(e, 'تعذر تنفيذ الطلب'));
                      }
                    },
              child: Text(otpSent ? 'تحديث كلمة المرور' : 'إرسال رمز التحقق', style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _loginWithGoogle() async {
    setState(() => _loginState = LoginState.loading);
    try {
      final result = await GoogleAuthService.signIn();

      if (!result.success) {
        if (mounted) {
          setState(() => _loginState = LoginState.normal);
          if (result.errorMessage != null && !result.errorMessage!.contains('إلغاء')) {
            _showErrorSnackBar(result.errorMessage!);
          }
        }
        return;
      }

      final user = result.user;
      final bool isOnboarded = user != null && user['is_onboarded'] == true;

      if (mounted) {
        setState(() => _loginState = LoginState.success);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('مرحباً بك ${user?['name'] ?? ''}، تم تسجيل دخولك بنجاح عبر Google 🎉'),
            backgroundColor: Colors.green[700],
            behavior: SnackBarBehavior.floating,
          ),
        );
        await Future.delayed(const Duration(milliseconds: 600));
        if (mounted) {
          if (!isOnboarded) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => OnboardingStepperScreen(initialUser: user)),
            );
          } else {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const MainScaffold()),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loginState = LoginState.normal);
        _showErrorSnackBar('حدث خطأ أثناء الاتصال بحساب Google: $e');
      }
    }
  }

  Future<void> _loginWithApple() async {
    setState(() => _loginState = LoginState.loading);
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final fullName = [
        credential.givenName ?? '',
        credential.familyName ?? '',
      ].where((s) => s.trim().isNotEmpty).join(' ').trim();

      final response = await ApiClient.post('/auth/apple', data: {
        'identity_token': credential.identityToken,
        'authorization_code': credential.authorizationCode,
        'apple_id': credential.userIdentifier,
        'email': credential.email,
        if (fullName.isNotEmpty) 'name': fullName,
      });

      final data = response.data;
      if (data['access_token'] != null) {
        final user = Map<String, dynamic>.from(data['user'] ?? {});
        await SessionService.saveSession(
          token: data['access_token'].toString(),
          user: user,
          rememberMe: true,
        );
        await FavoritesService.syncFromBackend();
        await PushNotificationService.syncTokenWithBackend();

        final bool isOnboarded = user['is_onboarded'] == true;
        if (mounted) {
          setState(() => _loginState = LoginState.success);
          await Future.delayed(const Duration(milliseconds: 500));
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => isOnboarded
                  ? const MainScaffold()
                  : OnboardingStepperScreen(initialUser: user),
            ),
          );
        }
      } else {
        if (mounted) {
          setState(() => _loginState = LoginState.normal);
          _showErrorSnackBar(data['message'] ?? 'فشل تسجيل الدخول عبر Apple');
        }
      }
    } on SignInWithAppleAuthorizationException catch (e) {
      if (mounted) {
        setState(() => _loginState = LoginState.normal);
        if (e.code != AuthorizationErrorCode.canceled) {
          _showErrorSnackBar('تعذر التحقق عبر Apple: ${e.message}');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loginState = LoginState.normal);
        _showErrorSnackBar(AppHelpers.extractErrorMessage(e, 'حدث خطأ أثناء تسجيل الدخول عبر Apple'));
      }
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildButtonChild() {
    switch (_loginState) {
      case LoginState.loading:
        return const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text(
              'جاري التحقق الآمن...',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        );
      case LoginState.success:
        return const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, color: Colors.white, size: 24),
            SizedBox(width: 8),
            Text(
              'تم الدخول بنجاح',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        );
      case LoginState.normal:
        return const Text(
          'تسجيل الدخول',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),
                  
                  // Official Carmall Brand Header
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.borderLight, width: 2.0),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/appicon.png',
                              width: 88,
                              height: 88,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Carmall',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'تسجيل الدخول الآمن لمنصة المزادات والسيارات',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 24),
                  
                  // Username / Email / Phone Input
                  TextFormField(
                    controller: _emailController,
                    style: const TextStyle(color: Colors.white),
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.surfaceLight,
                      hintText: 'البريد الإلكتروني أو رقم الهاتف',
                      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
                      prefixIcon: const Icon(Icons.person_outline_rounded, color: AppColors.accent),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.borderLight),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.accent, width: 1.2),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال البريد أو رقم الهاتف';
                      }
                      return null;
                    },
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Password Input
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.surfaceLight,
                      hintText: 'كلمة المرور',
                      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
                      prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.accent),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: Colors.white54,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.borderLight),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.accent, width: 1.2),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'يرجى إدخال كلمة المرور';
                      }
                      return null;
                    },
                  ),
                  
                  const SizedBox(height: 10),

                  // Remember Me & Forgot Password Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: _rememberMe,
                            activeColor: AppColors.accent,
                            side: const BorderSide(color: AppColors.borderLight),
                            onChanged: (val) => setState(() => _rememberMe = val ?? true),
                          ),
                          const Text('تذكرني (حفظ الدخول)', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                        ],
                      ),
                      TextButton(
                        onPressed: _showForgotPasswordDialog,
                        child: const Text('نسيت كلمة المرور؟', style: TextStyle(color: AppColors.accent, fontSize: 12.5)),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Login Button
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _loginState == LoginState.normal ? _login : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _loginState == LoginState.success ? Colors.green : AppColors.accent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: _buildButtonChild(),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Sign Up Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('ليس لديك حساب؟ ', style: TextStyle(color: Colors.white70)),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => const RegisterScreen()),
                          );
                        },
                        child: const Text(
                          'سجل الآن (خطوات)',
                          style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 26),
                  
                  // Divider
                  const Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.borderLight, endIndent: 12)),
                      Text('أو الدخول السريع عبر', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      Expanded(child: Divider(color: AppColors.borderLight, indent: 12)),
                    ],
                  ),
                  
                  const SizedBox(height: 18),
                  
                  // Google Login Button (Modern Flat)
                  InkWell(
                    onTap: _loginState == LoginState.normal ? _loginWithGoogle : null,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderLight, width: 1.0),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppCachedImage(
                            imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/120px-Google_%22G%22_logo.svg.png',
                            width: 22,
                            height: 22,
                            errorWidget: const Icon(Icons.g_mobiledata, color: Colors.white, size: 28),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'المتابعة بحساب Google',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!kIsWeb && Platform.isIOS) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      child: SignInWithAppleButton(
                        onPressed: _loginState == LoginState.normal ? _loginWithApple : () {},
                        text: 'الدخول بواسطة Apple',
                        style: SignInWithAppleButtonStyle.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _loginState == LoginState.normal
                        ? () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (_) => const MainScaffold()),
                            );
                          }
                        : null,
                    icon: const Icon(Icons.explore_outlined, color: Colors.white70, size: 18),
                    label: const Text(
                      'تصفح التطبيق كزائر (بدون تسجيل)',
                      style: TextStyle(color: Colors.white70, fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      side: const BorderSide(color: AppColors.borderLight),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
