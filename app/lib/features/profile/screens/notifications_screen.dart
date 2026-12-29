import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/push_notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isLoading = true;
  List<dynamic> _notifications = [];

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    try {
      final token = await SessionService.getToken();
      final endpoint = token != null ? '/notifications' : '/public-notifications';
      final response = await ApiClient.get(endpoint);

      if (response.statusCode == 200 && response.data['data'] != null && mounted) {
        final list = response.data['data'] as List;
        if (token != null) {
          PushNotificationService.unreadCountNotifier.value =
              list.where((n) => n['is_read'] != true && n['is_read'] != 1).length;
        }
        setState(() {
          _notifications = list;
          _isLoading = false;
        });
        return;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
        );
      }
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      final token = await SessionService.getToken();
      if (token != null) {
        await ApiClient.post('/notifications/read-all');
        PushNotificationService.unreadCountNotifier.value = 0;
      }
      if (mounted) {
        setState(() {
          for (var n in _notifications) {
            n['is_read'] = true;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تعيين جميع الإشعارات كمقروءة'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: const Text('مركز الإشعارات والتنبيهات', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all_rounded, color: AppColors.accent),
            tooltip: 'تعيين الكل كمقروء',
            onPressed: _markAllAsRead,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : _notifications.isEmpty
              ? const Center(
                  child: Text('لا توجد إشعارات حالياً', style: TextStyle(color: Colors.white54, fontSize: 16)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _notifications.length,
                  itemBuilder: (context, index) {
                    final notif = _notifications[index];
                    final isRead = notif['is_read'] == true;
                    final timeText = notif['time'] ?? notif['created_at']?.toString().split('T').first ?? 'الآن';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isRead ? AppColors.surfaceDark : AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isRead ? AppColors.borderLight : AppColors.accent.withOpacity(0.4),
                          width: 1.0,
                        ),
                      ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _getNotificationColor(notif['type']).withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _getNotificationIcon(notif['type']),
                          color: _getNotificationColor(notif['type']),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    notif['title'],
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: isRead ? FontWeight.w600 : FontWeight.bold,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                                if (!isRead)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.accent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              notif['body'],
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              timeText,
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'auction_outbid':
        return Colors.redAccent;
      case 'auction_started':
        return AppColors.accent;
      case 'wallet':
        return Colors.greenAccent;
      default:
        return Colors.blueAccent;
    }
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'auction_outbid':
        return Icons.gavel_rounded;
      case 'auction_started':
        return Icons.play_arrow_rounded;
      case 'wallet':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }
}
