class ApiConstants {
  // Base URL for Backend API (الرابط الرسمي للإنتاج على هوستنجر)
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://carmall.online/api',
  );

  // محاكي الأندرويد المحلي (Android Emulator Direct):
  static const String emulatorUrl = 'http://10.0.2.2:8000/api';

  // Laragon المحلي على المتصفح/ويندوز:
  static const String laragonUrl = 'http://carmall.test/backend/public/api';

  static Map<String, dynamic> get defaultHeaders => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (baseUrl.contains('ngrok')) 'ngrok-skip-browser-warning': 'true',
  };
}
