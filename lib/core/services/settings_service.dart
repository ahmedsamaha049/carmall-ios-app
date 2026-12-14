import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String _keyThemeMode = 'app_theme_mode';
  static const String _keyLanguage = 'app_language_code';
  static const String _keyCountry = 'app_selected_country';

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
