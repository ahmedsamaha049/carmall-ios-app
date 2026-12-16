import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// خدمة إدارة جلسة المستخدم الآمنة
/// تستخدم FlutterSecureStorage للبيانات الحساسة (Auth Tokens) بتشفير عتادي عبر Keystore / Keychain
/// مع الحفاظ على التفضيلات العامة داخل SharedPreferences
class SessionService {
  static final ValueNotifier<bool> isLoggedInNotifier = ValueNotifier<bool>(false);

  static const String _tokenKey = 'auth_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userKey = 'user_data';
  static const String _rememberMeKey = 'remember_me';

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      resetOnError: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  /// تهيئة حالة تسجيل الدخول عند بدء التطبيق
  static Future<void> init() async {
    isLoggedInNotifier.value = await isLoggedIn();
  }

  /// حفظ بيانات الجلسة بشكل مشفر
  static Future<void> saveSession({
    required String token,
    required Map<String, dynamic> user,
    String? refreshToken,
    bool rememberMe = true,
  }) async {
    // 1. التخزين المشفر للتوكنات الحساسة
    await _secureStorage.write(key: _tokenKey, value: token);
    if (refreshToken != null) {
      await _secureStorage.write(key: _refreshTokenKey, value: refreshToken);
    }

    // 2. تخزين بيانات المستخدم والتفضيلات
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user));
    await prefs.setBool(_rememberMeKey, rememberMe);

    // تنظيف أي توكن قديم مخزن في SharedPreferences بدون تشفير
    if (prefs.containsKey(_tokenKey)) {
      await prefs.remove(_tokenKey);
    }

    isLoggedInNotifier.value = token.isNotEmpty;
  }

  /// استرجاع توكن الوصول المشفر
  static Future<String?> getToken() async {
    try {
      final token = await _secureStorage.read(key: _tokenKey);
      if (token != null && token.isNotEmpty) {
        return token;
      }
    } catch (_) {
      // في حال وجود مشكلة في فك التشفير
    }

    // هجرة تلقائية سلسة في حال كان التوكن مخزناً سابقاً في SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    final legacyToken = prefs.getString(_tokenKey);
    if (legacyToken != null && legacyToken.isNotEmpty) {
      await _secureStorage.write(key: _tokenKey, value: legacyToken);
      await prefs.remove(_tokenKey);
      return legacyToken;
    }

    return null;
  }

  /// استرجاع توكن التجديد
  static Future<String?> getRefreshToken() async {
    try {
      return await _secureStorage.read(key: _refreshTokenKey);
    } catch (_) {
      return null;
    }
  }

  /// استرجاع بيانات المستخدم
  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString(_userKey);
    if (userStr != null) {
      try {
        return jsonDecode(userStr);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// فحص تذكرني
  static Future<bool> isRemembered() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_rememberMeKey) ?? true;
  }

  /// هل المستخدم مسجل دخول حالياً
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    final loggedIn = token != null && token.isNotEmpty;
    if (isLoggedInNotifier.value != loggedIn) {
      isLoggedInNotifier.value = loggedIn;
    }
    return loggedIn;
  }

  /// تحديث بيانات المستخدم
  static Future<void> updateUser(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user));
  }

  /// مسح الجلسة بالكامل عند تسجيل الخروج
  static Future<void> clearSession() async {
    try {
      await _secureStorage.delete(key: _tokenKey);
      await _secureStorage.delete(key: _refreshTokenKey);
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    isLoggedInNotifier.value = false;
    await prefs.remove(_rememberMeKey);
  }
}
