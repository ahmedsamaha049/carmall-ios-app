import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LibyanCity {
  final String name;
  final String region;
  final double latitude;
  final double longitude;

  const LibyanCity({
    required this.name,
    required this.region,
    required this.latitude,
    required this.longitude,
  });
}

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  static const String _prefCityKey = 'user_selected_city';
  static const String _prefLatKey = 'user_selected_lat';
  static const String _prefLngKey = 'user_selected_lng';

  // القائمة الرسمية لمدن ومناطق دولة ليبيا مع الإحداثيات الجغرافية
  static const List<LibyanCity> libyanCities = [
    LibyanCity(name: 'طرابلس', region: 'المنطقة الغربية (العاصمة)', latitude: 32.8872, longitude: 13.1913),
    LibyanCity(name: 'مصراتة', region: 'المنطقة الوسطى', latitude: 32.3754, longitude: 15.0925),
    LibyanCity(name: 'بنغازي', region: 'المنطقة الشرقية', latitude: 32.1167, longitude: 20.0667),
    LibyanCity(name: 'الزاوية', region: 'المنطقة الغربية', latitude: 32.7522, longitude: 12.7278),
    LibyanCity(name: 'زليتن', region: 'المنطقة الوسطى', latitude: 32.4674, longitude: 14.5687),
    LibyanCity(name: 'الخمس', region: 'المنطقة الغربية', latitude: 32.6486, longitude: 14.2619),
    LibyanCity(name: 'البيضاء', region: 'منطقة الجبل الأخضر', latitude: 32.7628, longitude: 21.7551),
    LibyanCity(name: 'طبرق', region: 'المنطقة الشرقية', latitude: 32.0836, longitude: 23.9764),
    LibyanCity(name: 'سبها', region: 'المنطقة الجنوبية', latitude: 27.0377, longitude: 14.4283),
    LibyanCity(name: 'سرت', region: 'المنطقة الوسطى', latitude: 31.2089, longitude: 16.5887),
    LibyanCity(name: 'غريان', region: 'الجبل الغربي', latitude: 32.1722, longitude: 13.0203),
    LibyanCity(name: 'درنة', region: 'المنطقة الشرقية', latitude: 32.7670, longitude: 22.6367),
    LibyanCity(name: 'صبراتة', region: 'المنطقة الغربية', latitude: 32.7933, longitude: 12.4885),
    LibyanCity(name: 'تاجوراء', region: 'طرابلس الكبرى', latitude: 32.8817, longitude: 13.3444),
    LibyanCity(name: 'جنزور', region: 'طرابلس الكبرى', latitude: 32.8167, longitude: 13.0167),
  ];

  static final ValueNotifier<String> currentCityNotifier = ValueNotifier<String>('طرابلس');
  static final ValueNotifier<Position?> currentPositionNotifier = ValueNotifier<Position?>(null);
  static final ValueNotifier<bool> isLocatingNotifier = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> isAutoGpsNotifier = ValueNotifier<bool>(false);

  /// تهيئة الخدمة وقراءة المدينة المحفوظة
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCity = prefs.getString(_prefCityKey);
      if (savedCity != null && savedCity.isNotEmpty) {
        currentCityNotifier.value = savedCity;
      }
      final savedLat = prefs.getDouble(_prefLatKey);
      final savedLng = prefs.getDouble(_prefLngKey);
      if (savedLat != null && savedLng != null) {
        currentPositionNotifier.value = Position(
          longitude: savedLng,
          latitude: savedLat,
          timestamp: DateTime.now(),
          accuracy: 0.0,
          altitude: 0.0,
          altitudeAccuracy: 0.0,
          heading: 0.0,
          headingAccuracy: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
        );
      }
    } catch (e) {
      debugPrint('LocationService init error: $e');
    }
  }

  /// التحديد التلقائي للموقع والمدينة الأقرب عبر GPS الهاتف
  static Future<String> detectLocationAuto() async {
    isLocatingNotifier.value = true;
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        isLocatingNotifier.value = false;
        return currentCityNotifier.value;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          isLocatingNotifier.value = false;
          return currentCityNotifier.value;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        isLocatingNotifier.value = false;
        return currentCityNotifier.value;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      currentPositionNotifier.value = position;
      isAutoGpsNotifier.value = true;

      // حساب المسافة إلى كل المدن الليبية وتحديد الأقرب
      String closestCity = 'طرابلس';
      double minDistance = double.infinity;

      for (final city in libyanCities) {
        final dist = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          city.latitude,
          city.longitude,
        );
        if (dist < minDistance) {
          minDistance = dist;
          closestCity = city.name;
        }
      }

      currentCityNotifier.value = closestCity;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefCityKey, closestCity);
      await prefs.setDouble(_prefLatKey, position.latitude);
      await prefs.setDouble(_prefLngKey, position.longitude);

      isLocatingNotifier.value = false;
      return closestCity;
    } catch (e) {
      debugPrint('Error detecting location: $e');
      isLocatingNotifier.value = false;
      return currentCityNotifier.value;
    }
  }

  /// تعيين المدينة يدوياً عند اختيار المستخدم من القائمة
  static Future<void> setCityManually(String cityName) async {
    currentCityNotifier.value = cityName;
    isAutoGpsNotifier.value = false;

    // تعيين إحداثيات المدينة التقريبية
    final city = libyanCities.firstWhere(
      (c) => c.name == cityName,
      orElse: () => libyanCities.first,
    );

    currentPositionNotifier.value = Position(
      longitude: city.longitude,
      latitude: city.latitude,
      timestamp: DateTime.now(),
      accuracy: 0.0,
      altitude: 0.0,
      altitudeAccuracy: 0.0,
      heading: 0.0,
      headingAccuracy: 0.0,
      speed: 0.0,
      speedAccuracy: 0.0,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefCityKey, cityName);
    await prefs.setDouble(_prefLatKey, city.latitude);
    await prefs.setDouble(_prefLngKey, city.longitude);
  }

  /// حساب المسافة بالكيلومتر بين إحداثيات سيارة وموقع المستخدم
  static double? getDistanceTo(double? carLat, double? carLng) {
    if (carLat == null || carLng == null || currentPositionNotifier.value == null) {
      return null;
    }
    final userPos = currentPositionNotifier.value!;
    final meters = Geolocator.distanceBetween(
      userPos.latitude,
      userPos.longitude,
      carLat,
      carLng,
    );
    return meters / 1000.0;
  }
}

