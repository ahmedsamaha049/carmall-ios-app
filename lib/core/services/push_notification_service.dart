import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../features/auctions/screens/live_auction_room.dart';
import '../../features/profile/screens/notifications_screen.dart';
import '../network/api_client.dart';
import '../theme/app_colors.dart';
import 'session_service.dart';

const String kHighPriorityChannelId = 'carmall_high_priority';
const String kHighPriorityChannelName = 'تنبيهات كار مول العاجلة والمزادات';

final FlutterLocalNotificationsPlugin _localNotificationsPlugin = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}

  // إذا كانت الرسالة لا تحتوي على notification جاهز (data-only) نظهرها محلياً بالصوت المميز
  if (message.notification == null && message.data.isNotEmpty) {
    await PushNotificationService._ensureLocalPluginInitialized();
    await PushNotificationService._showOsNotification(
      id: message.hashCode,
      title: message.data['title']?.toString() ?? 'تنبيه من CarMall',
      body: message.data['body']?.toString() ?? '',
      payload: message.data['auction_id']?.toString() ?? '',
    );
  }
}

class PushNotificationService {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  static bool _initialized = false;
  static AudioPlayer? _alertPlayer;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await _ensureLocalPluginInitialized();
      await Firebase.initializeApp();

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // مزامنة التوكن حالياً وعند تجدده
      await syncTokenWithBackend();
      messaging.onTokenRefresh.listen((_) => syncTokenWithBackend());

      // إشعارات والتطبيق مفتوح (Foreground): صوت مميز + شريط إشعار فاخر
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // الضغط على إشعار من الخلفية أو أثناء إغلاق التطبيق
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);
      final initialMsg = await messaging.getInitialMessage();
      if (initialMsg != null) {
        Future.delayed(const Duration(milliseconds: 900), () {
          _handleMessageTap(initialMsg);
        });
      }
    } catch (e) {
      debugPrint('PushNotificationService init notice: $e');
    }
  }

  static Future<void> _ensureLocalPluginInitialized() async {
    const androidInit = AndroidInitializationSettings('@mipmap/launcher_icon');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _localNotificationsPlugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (details) {
        final payload = details.payload;
        if (payload != null && payload.isNotEmpty) {
          _navigateByAuctionId(int.tryParse(payload));
        }
      },
    );

    final androidPlugin = _localNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          kHighPriorityChannelId,
          kHighPriorityChannelName,
          description: 'تنبيهات المزادات المباشرة والمزايدات الأعلى والموافقات الفورية',
          importance: Importance.max,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('carmall_alert'),
          enableVibration: true,
        ),
      );
    }
  }

  static Future<void> _showOsNotification({
    required int id,
    required String title,
    required String body,
    String payload = '',
  }) async {
    const androidDetails = AndroidNotificationDetails(
      kHighPriorityChannelId,
      kHighPriorityChannelName,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('carmall_alert'),
      icon: '@mipmap/launcher_icon',
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    await _localNotificationsPlugin.show(
      id,
      title,
      body,
      const NotificationDetails(android: androidDetails, iOS: iosDetails),
      payload: payload,
    );
  }

  static Future<void> syncTokenWithBackend() async {
    try {
      final isLoggedIn = await SessionService.isLoggedIn();
      if (!isLoggedIn) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;

      await ApiClient.post('/user/fcm-token', data: {
        'fcm_token': token,
        'platform': Platform.isIOS ? 'ios' : 'android',
      });
    } catch (_) {}
  }

  static Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final title = message.notification?.title ?? message.data['title']?.toString() ?? 'تنبيه جديد';
    final body = message.notification?.body ?? message.data['body']?.toString() ?? '';
    final auctionId = int.tryParse(message.data['auction_id']?.toString() ?? '');

    // تشغيل نغمة التنبيه المميزة
    try {
      _alertPlayer ??= AudioPlayer();
      _alertPlayer!.audioCache.prefix = 'assets/';
      await _alertPlayer!.play(AssetSource('audio/carmall_alert.wav'), volume: 0.85);
    } catch (_) {}

    // إظهار بانر تنبيه علوي مميز داخل التطبيق
    final ctx = navigatorKey.currentContext;
    if (ctx != null && ctx.mounted) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          backgroundColor: const Color(0xFF1A2234),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.accent, width: 1.2),
          ),
          duration: const Duration(seconds: 5),
          content: InkWell(
            onTap: () {
              ScaffoldMessenger.of(ctx).hideCurrentSnackBar();
              _navigateByAuctionId(auctionId);
            },
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.notifications_active_rounded, color: AppColors.accent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      if (body.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(body, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                      ],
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

  static void _handleMessageTap(RemoteMessage message) {
    final auctionId = int.tryParse(message.data['auction_id']?.toString() ?? '');
    _navigateByAuctionId(auctionId);
  }

  static void _navigateByAuctionId(int? auctionId) {
    final nav = navigatorKey.currentState;
    if (nav == null) return;
    if (auctionId != null) {
      nav.push(MaterialPageRoute(builder: (_) => LiveAuctionRoom(auctionData: {'id': auctionId})));
    } else {
      nav.push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
    }
  }
}
