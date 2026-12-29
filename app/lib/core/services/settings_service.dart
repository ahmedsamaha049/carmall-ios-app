import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';

class SettingsService {
  static const String _keyThemeMode = 'app_theme_mode';
  static const String _keyLanguage = 'app_language_code';
  static const String _keyCountry = 'app_selected_country';
  static const String _keyNotificationSound = 'app_notification_sound';

  // Available Currencies (Item 5: LYD default + USD + EUR)
  static const List<Map<String, String>> availableCurrencies = [
    {'code': 'LYD', 'symbol': 'د.ل', 'name_ar': 'دينار ليبي'},
    {'code': 'USD', 'symbol': '\$', 'name_ar': 'دولار أمريكي'},
    {'code': 'EUR', 'symbol': '€', 'name_ar': 'يورو'},
  ];

  static String currencySymbol(String? code) {
    switch ((code ?? 'LYD').toUpperCase()) {
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      default:
        return 'د.ل';
    }
  }

  // Available Countries
  static const List<Map<String, dynamic>> availableCountries = [
    {
      'code': 'LY',
      'name_ar': 'ليبيا',
      'name_en': 'Libya',
      'currency_ar': 'د.ل',
      'currency_en': 'LYD',
      'dial_code': '+218',
      'flag': '🇱🇾',
    },
    {
      'code': 'EG',
      'name_ar': 'مصر',
      'name_en': 'Egypt',
      'currency_ar': 'ج.م',
      'currency_en': 'EGP',
      'dial_code': '+20',
      'flag': '🇪🇬',
    },
    {
      'code': 'SA',
      'name_ar': 'المملكة العربية السعودية',
      'name_en': 'Saudi Arabia',
      'currency_ar': 'ر.س',
      'currency_en': 'SAR',
      'dial_code': '+966',
      'flag': '🇸🇦',
    },
    {
      'code': 'AE',
      'name_ar': 'الإمارات العربية المتحدة',
      'name_en': 'UAE',
      'currency_ar': 'د.إ',
      'currency_en': 'AED',
      'dial_code': '+971',
      'flag': '🇦🇪',
    },
    {
      'code': 'KW',
      'name_ar': 'الكويت',
      'name_en': 'Kuwait',
      'currency_ar': 'د.ك',
      'currency_en': 'KWD',
      'dial_code': '+965',
      'flag': '🇰🇼',
    },
    {
      'code': 'QA',
      'name_ar': 'قطر',
      'name_en': 'Qatar',
      'currency_ar': 'ر.ق',
      'currency_en': 'QAR',
      'dial_code': '+974',
      'flag': '🇶🇦',
    },
    {
      'code': 'OM',
      'name_ar': 'عمان',
      'name_en': 'Oman',
      'currency_ar': 'ر.ع',
      'currency_en': 'OMR',
      'dial_code': '+968',
      'flag': '🇴🇲',
    },
  ];

  // Default values
  static final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(ThemeMode.dark);
  static final ValueNotifier<Locale> localeNotifier = ValueNotifier<Locale>(const Locale('ar'));
  static final ValueNotifier<Map<String, dynamic>> countryNotifier = ValueNotifier<Map<String, dynamic>>(availableCountries[0]);
  static final ValueNotifier<String> supportPhoneNotifier = ValueNotifier<String>('+218 91-4126646');
  static final ValueNotifier<String> supportWhatsappNotifier = ValueNotifier<String>('+218914126646');
  static final ValueNotifier<String> bankNameNotifier = ValueNotifier<String>('مصرف الوحدة');
  static final ValueNotifier<String> bankAccountNotifier = ValueNotifier<String>('106005329590011');
  static final ValueNotifier<String> bankIbanNotifier = ValueNotifier<String>('LY37005106106005329590011');
  static final ValueNotifier<String> notificationSoundNotifier = ValueNotifier<String>('notification_chime');

  /// Initialize stored preferences
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Theme
      final themeStr = prefs.getString(_keyThemeMode);
      if (themeStr == 'light') {
        themeModeNotifier.value = ThemeMode.light;
      } else {
        themeModeNotifier.value = ThemeMode.dark;
      }

      // Language
      final langCode = prefs.getString(_keyLanguage);
      if (langCode == 'en') {
        localeNotifier.value = const Locale('en');
      } else {
        localeNotifier.value = const Locale('ar');
      }

      // Country
      final countryJson = prefs.getString(_keyCountry);
      if (countryJson != null) {
        try {
          final decoded = jsonDecode(countryJson);
          if (decoded is Map<String, dynamic>) {
            countryNotifier.value = decoded;
          }
        } catch (_) {}
      }
      // Notification sound preference
      final soundKey = prefs.getString(_keyNotificationSound);
      if (soundKey != null && soundKey.isNotEmpty) {
        notificationSoundNotifier.value = soundKey;
      }

      // Refresh remote admin settings quietly (Item 15, 16)
      fetchRemoteSettings();
    } catch (_) {}
  }

  static Future<void> fetchRemoteSettings() async {
    try {
      final res = await ApiClient.get('/metadata/settings');
      if (res.statusCode == 200 && res.data is Map) {
        final d = res.data as Map;
        if (d['support_phone'] != null && d['support_phone'].toString().trim().isNotEmpty) {
          supportPhoneNotifier.value = d['support_phone'].toString().trim();
        }
        if (d['support_whatsapp'] != null && d['support_whatsapp'].toString().trim().isNotEmpty) {
          supportWhatsappNotifier.value = d['support_whatsapp'].toString().trim();
        }
        if (d['bank_name'] != null && d['bank_name'].toString().trim().isNotEmpty) {
          bankNameNotifier.value = d['bank_name'].toString().trim();
        }
        if (d['bank_account_number'] != null && d['bank_account_number'].toString().trim().isNotEmpty) {
          bankAccountNotifier.value = d['bank_account_number'].toString().trim();
        }
        if (d['bank_iban'] != null && d['bank_iban'].toString().trim().isNotEmpty) {
          bankIbanNotifier.value = d['bank_iban'].toString().trim();
        }
      }
    } catch (_) {}
  }

  static Future<void> setNotificationSound(String soundKey) async {
    notificationSoundNotifier.value = soundKey;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyNotificationSound, soundKey);
    try {
      await ApiClient.post('/user/notification-sound', data: {'notification_sound': soundKey});
    } catch (_) {}
  }

  /// Toggle or set theme mode
  static Future<void> setThemeMode(ThemeMode mode) async {
    themeModeNotifier.value = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeMode, mode == ThemeMode.light ? 'light' : 'dark');
  }

  static Future<void> toggleTheme() async {
    final newMode = themeModeNotifier.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await setThemeMode(newMode);
  }

  /// Set app language
  static Future<void> setLanguage(String code) async {
    localeNotifier.value = Locale(code);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLanguage, code);
  }

  /// Set selected country
  static Future<void> setCountry(Map<String, dynamic> country) async {
    countryNotifier.value = country;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCountry, jsonEncode(country));
  }

  static bool get isDark => themeModeNotifier.value == ThemeMode.dark;
  static bool get isArabic => localeNotifier.value.languageCode == 'ar';
}
