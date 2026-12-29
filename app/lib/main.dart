import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:device_preview/device_preview.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme/app_theme.dart';
import 'core/services/settings_service.dart';
import 'core/services/favorites_service.dart';
import 'core/services/location_service.dart';
import 'core/services/push_notification_service.dart';
import 'core/services/session_service.dart';
import 'core/widgets/main_scaffold.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/auth/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SettingsService.init();
  await SessionService.init();
  await FavoritesService.init();
  await LocationService.init();
  await PushNotificationService.init();
  runApp(
    DevicePreview(
      enabled: kIsWeb,
      defaultDevice: Devices.ios.iPhone13ProMax,
      isToolbarVisible: true,
      storage: DevicePreviewStorage.none(),
      builder: (context) => const CarMallApp(),
    ),
  );
}

class CarMallApp extends StatelessWidget {
  const CarMallApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: SettingsService.themeModeNotifier,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<Locale>(
          valueListenable: SettingsService.localeNotifier,
          builder: (context, locale, _) {
            return MaterialApp(
              useInheritedMediaQuery: true,
              builder: DevicePreview.appBuilder,
              navigatorKey: PushNotificationService.navigatorKey,
              title: 'Car Mall',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: themeMode,
              locale: locale,
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [
                Locale('ar', 'SA'),
                Locale('en', 'US'),
              ],
              routes: {
                '/home': (context) => const MainScaffold(),
                '/login': (context) => const LoginScreen(),
                '/register': (context) => const RegisterScreen(),
              },
              home: const SplashScreen(),
            );
          },
        );
      },
    );
  }
}
