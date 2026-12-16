import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';
import 'session_service.dart';

class FavoritesService {
  static const String _keyFavorites = 'user_favorites_v2';
  static final ValueNotifier<List<Map<String, dynamic>>> favoritesNotifier =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString(_keyFavorites);
      if (str != null) {
        final decoded = jsonDecode(str);
        if (decoded is List) {
          favoritesNotifier.value = List<Map<String, dynamic>>.from(decoded);
        }
      }
      await syncFromBackend();
    } catch (_) {}
  }

  /// مزامنة المفضلة الحقيقية من قاعدة البيانات للمستخدم المسجل
  static Future<void> syncFromBackend() async {
    try {
      if (!await SessionService.isLoggedIn()) return;
      final res = await ApiClient.get('/favorites');
      if (res.statusCode == 200 && res.data['data'] is List) {
        final list = (res.data['data'] as List)
            .map((v) => _normalizeVehicle(Map<String, dynamic>.from(v)))
            .toList();
        favoritesNotifier.value = list;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_keyFavorites, jsonEncode(list));
      }
    } catch (_) {}
  }

  static Future<void> clearLocal() async {
    favoritesNotifier.value = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyFavorites);
  }

  static bool isFavorite(dynamic vehicleId) {
    if (vehicleId == null) return false;
    final idStr = vehicleId.toString();
    return favoritesNotifier.value.any((item) => item['id']?.toString() == idStr);
  }

  static Map<String, dynamic> _normalizeVehicle(Map<String, dynamic> vehicle) {
    return {
      'id': vehicle['id'],
      'title': vehicle['ad_title'] ??
          vehicle['title'] ??
          '${vehicle['make'] ?? ''} ${vehicle['model'] ?? ''}'.trim(),
      'make': vehicle['make'] ?? '',
      'model': vehicle['model'] ?? '',
      'year': vehicle['year'] ?? '',
      'price': vehicle['price'] ?? vehicle['current_bid'] ?? vehicle['start_price'] ?? '0',
      'city': vehicle['city'] ?? vehicle['neighborhood'] ?? '',
      'is_auction': vehicle['is_auction'] == true || vehicle['is_auction'] == 1,
      'is_for_rent': vehicle['is_for_rent'] == true || vehicle['is_for_rent'] == 1,
      'images': vehicle['images'] ?? [],
      'image': (vehicle['images'] is List && (vehicle['images'] as List).isNotEmpty)
          ? vehicle['images'][0]
          : (vehicle['image'] ?? vehicle['main_image'] ?? ''),
      'saved_at': DateTime.now().toIso8601String(),
    };
  }

  static Future<bool> toggleFavorite(Map<String, dynamic> vehicle) async {
    final prefs = await SharedPreferences.getInstance();
    final current = List<Map<String, dynamic>>.from(favoritesNotifier.value);
    final vehicleId = vehicle['id']?.toString();

    final existingIndex = current.indexWhere((item) => item['id']?.toString() == vehicleId);

    bool added = false;
    if (existingIndex >= 0) {
      current.removeAt(existingIndex);
      added = false;
    } else {
      current.insert(0, _normalizeVehicle(vehicle));
      added = true;
    }

    favoritesNotifier.value = current;
    await prefs.setString(_keyFavorites, jsonEncode(current));

    if (vehicle['id'] != null && await SessionService.isLoggedIn()) {
      try {
        await ApiClient.post('/favorites/toggle', data: {'vehicle_id': vehicle['id']});
      } catch (_) {}
    }

    return added;
  }

  static Future<void> removeFavorite(dynamic vehicleId) async {
    if (vehicleId == null) return;
    final prefs = await SharedPreferences.getInstance();
    final current = List<Map<String, dynamic>>.from(favoritesNotifier.value);
    current.removeWhere((item) => item['id']?.toString() == vehicleId.toString());
    favoritesNotifier.value = current;
    await prefs.setString(_keyFavorites, jsonEncode(current));

    if (await SessionService.isLoggedIn()) {
      try {
        await ApiClient.post('/favorites/toggle', data: {'vehicle_id': vehicleId});
      } catch (_) {}
    }
  }
}
