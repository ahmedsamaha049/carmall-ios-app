import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../network/api_client.dart';
import '../utils/app_helpers.dart';
import 'favorites_service.dart';
import 'push_notification_service.dart';
import 'session_service.dart';

class GoogleAuthResult {
  final bool success;
  final String? errorMessage;
  final Map<String, dynamic>? user;
  final String? token;
  final bool isNewUser;

  GoogleAuthResult({
    required this.success,
    this.errorMessage,
    this.user,
    this.token,
    this.isNewUser = false,
  });
}

class GoogleAuthService {
  // Web Client ID from google-services.json (client_type: 3)
  static const String serverClientId =
      '853609528281-65havhut2lsn3dq7p9mb71m6jsr75s1a.apps.googleusercontent.com';

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: <String>[
      'email',
      'profile',
    ],
    serverClientId: serverClientId,
  );

  /// Performs Google Sign-In, retrieves authenticated Google user data,
  /// communicates with Laravel backend (/auth/google), and saves session.
  static Future<GoogleAuthResult> signIn() async {
    try {
      // 1. Trigger Google Sign-In sheet
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        // User canceled the sign-in flow
        return GoogleAuthResult(
          success: false,
          errorMessage: 'تم إلغاء تسجيل الدخول بواسطة المستخدم',
        );
      }

      final auth = await googleUser.authentication;
      final idToken = auth.idToken;
      final email = googleUser.email;
      final name = googleUser.displayName ?? email.split('@').first;
      final googleId = googleUser.id;
      final avatar = googleUser.photoUrl;

      debugPrint('Google Sign-In authenticated: $email ($name)');

      final response = await ApiClient.post('/auth/google', data: {
        'id_token': idToken,
        'email': email,
        'name': name,
        'google_id': googleId,
        'avatar': avatar,
      });

      final data = response.data;
      if (response.statusCode == 200 && data['access_token'] != null) {
        final token = data['access_token'].toString();
        final user = Map<String, dynamic>.from(data['user'] ?? {});
        final isNew = data['is_new_user'] == true;

        await SessionService.saveSession(
          token: token,
          user: user,
          rememberMe: true,
        );
        await FavoritesService.syncFromBackend();
        await PushNotificationService.syncTokenWithBackend();

        debugPrint('Google user saved to database & session established: ${user['name']} (ID: ${user['id']})');

        return GoogleAuthResult(
          success: true,
          token: token,
          user: user,
          isNewUser: isNew,
        );
      } else {
        return GoogleAuthResult(
          success: false,
          errorMessage: AppHelpers.extractErrorMessage(response, 'فشل الاتصال بقاعدة البيانات لتسجيل حساب Google'),
        );
      }
    } on DioException catch (dioErr) {
      return GoogleAuthResult(
        success: false,
        errorMessage: AppHelpers.extractErrorMessage(dioErr, 'تعذر الاتصال بخادم Carmall'),
      );
    } catch (e, stack) {
      debugPrint('GoogleAuthService error: $e\n$stack');
      return GoogleAuthResult(
        success: false,
        errorMessage: 'حدث خطأ أثناء تسجيل الدخول عبر Google: $e',
      );
    }
  }

  /// Sign out from Google
  static Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }
}

