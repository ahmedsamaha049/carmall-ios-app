import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/api_constants.dart';
import '../network/api_client.dart';
import '../services/session_service.dart';
import '../theme/app_colors.dart';

class AppHelpers {
  static final ImagePicker _picker = ImagePicker();

  /// استخراج الرابط الكامل لأي صورة أو أفاتار عبر مسار PHP المباشر (/api/media-stream?path=...) المتوافق مع الاستضافة المشتركة
  static String resolveMediaUrl(dynamic path) {
    if (path == null) return '';
    final str = path.toString().trim().replaceAll('\\', '/');
    if (str.isEmpty) return '';
    if (str.startsWith('assets/')) return str;

    final base = ApiConstants.baseUrl.endsWith('/')
        ? ApiConstants.baseUrl.substring(0, ApiConstants.baseUrl.length - 1)
        : ApiConstants.baseUrl;

    // إعادة توجيه روابط /api/media-stream أو /api/media/file/ أو /storage/ إلى السيرفر الحالي مع حفظ معامل ?v= لكسر الكاش
    if (str.contains('/api/media-stream')) {
      final parsed = Uri.tryParse(str);
      final p = parsed?.queryParameters['path'];
      if (p != null && p.isNotEmpty) {
        final v = parsed?.queryParameters['v'];
        final clean = p.replaceFirst(RegExp(r'^/+'), '');
        return '$base/media-stream?path=${Uri.encodeQueryComponent(clean)}${v != null && v.isNotEmpty ? '&v=${Uri.encodeQueryComponent(v)}' : ''}';
      }
    }

    final storageMatch = RegExp(r'(?:/api/media/file/|/storage/)(.+)$', caseSensitive: false).firstMatch(str);
    if (storageMatch != null) {
      final rest = storageMatch.group(1)!;
      final parts = rest.split('?');
      final rel = parts.first.replaceFirst(RegExp(r'^/+'), '');
      final query = parts.length > 1 ? parts[1] : '';
      final vParam = RegExp(r'(?:^|&)v=([^&]+)').firstMatch(query)?.group(1);
      return '$base/media-stream?path=${Uri.encodeQueryComponent(rel)}${vParam != null ? '&v=$vParam' : ''}';
    }

    if (str.startsWith('http://') || str.startsWith('https://')) {
      return str;
    }

    final clean = str.replaceFirst(RegExp(r'^/+'), '');
    final parts = clean.split('?');
    final rel = parts.first.startsWith('storage/')
        ? parts.first.substring('storage/'.length)
        : parts.first;
    final query = parts.length > 1 ? parts[1] : '';
    final vParam = RegExp(r'(?:^|&)v=([^&]+)').firstMatch(query)?.group(1);
    return '$base/media-stream?path=${Uri.encodeQueryComponent(rel)}${vParam != null ? '&v=$vParam' : ''}';
  }

  /// استخراج قائمة جميع روابط الصور الصالحة للمركبة (يفضل image_urls المرسلة من السيرفر)
  static List<String> getVehicleImages(Map<String, dynamic> item) {
    final imageUrls = item['image_urls'];
    if (imageUrls is List && imageUrls.isNotEmpty) {
      return imageUrls
          .map((e) => resolveMediaUrl(e))
          .where((u) => u.isNotEmpty)
          .toList();
    }
    final images = item['images'];
    if (images is List && images.isNotEmpty) {
      return images
          .map((e) => resolveMediaUrl(e))
          .where((u) => u.isNotEmpty)
          .toList();
    }
    final single = item['image'] ?? item['main_image'];
    if (single != null && single.toString().trim().isNotEmpty) {
      final resolved = resolveMediaUrl(single);
      if (resolved.isNotEmpty) return [resolved];
    }
    return [];
  }

  /// استخراج أول صورة صالحة (صورة الغلاف الرئيسية) من بيانات المركبة أو الإعلان
  static String getFirstVehicleImage(Map<String, dynamic> item) {
    final list = getVehicleImages(item);
    return list.isNotEmpty ? list.first : '';
  }

  /// استخراج رسالة الخطأ الحقيقية من استجابة السيرفر أو DioException
  static String extractErrorMessage(dynamic error, [String fallback = 'تعذر إتمام العملية، يرجى المحاولة لاحقاً']) {
    if (error is Response) {
      final data = error.data;
      if (data is Map) {
        if (data['message'] != null) return data['message'].toString();
        if (data['error'] != null) return data['error'].toString();
        if (data['errors'] is Map && (data['errors'] as Map).isNotEmpty) {
          final firstErr = (data['errors'] as Map).values.first;
          if (firstErr is List && firstErr.isNotEmpty) return firstErr.first.toString();
        }
      }
    } else if (error is DioException) {
      if (error.response != null) {
        return extractErrorMessage(error.response, fallback);
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return 'انتهت مهلة الاتصال بالخادم، يرجى المحاولة مرة أخرى';
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'تعذر الاتصال بالخادم، تأكد من اتصالك بالإنترنت';
      }
    }
    return fallback;
  }

  /// التحقق من تسجيل الدخول قبل تنفيذ الإجراءات المحمية بتصميم عصري فاخر (يدعم تصفح الزائر لمتجر Apple)
  static Future<bool> requireAuth(BuildContext context, {String actionName = 'إتمام هذا الإجراء'}) async {
    final loggedIn = await SessionService.isLoggedIn();
    if (loggedIn) return true;
    if (!context.mounted) return false;

    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
          decoration: const BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: AppColors.borderLight)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close_rounded, color: Colors.white54),
                  tooltip: 'إغلاق',
                ),
              ),
              Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accent.withOpacity(0.14),
                    border: Border.all(color: AppColors.accent.withOpacity(0.45), width: 1.5),
                  ),
                  child: const Icon(Icons.lock_person_rounded, color: AppColors.accent, size: 32),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'سجّل دخولك للمتابعة',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'يمكنك تصفح السيارات والمزادات بحرية. لـ«$actionName» يرجى تسجيل الدخول أو إنشاء حساب مجاني.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.55),
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(ctx, 'login'),
                icon: const Icon(Icons.login_rounded, color: Colors.white, size: 20),
                label: const Text(
                  'تسجيل الدخول',
                  style: TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(ctx, 'register'),
                icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 19),
                label: const Text(
                  'إنشاء حساب مجاني جديد',
                  style: TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  side: const BorderSide(color: AppColors.borderLight),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'متابعة التصفح كزائر',
                  style: TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (action == 'login' && context.mounted) {
      Navigator.pushNamed(context, '/login');
    } else if (action == 'register' && context.mounted) {
      Navigator.pushNamed(context, '/register');
    }
    return false;
  }

  /// نافذة الإبلاغ عن إعلان أو مستخدم مخالف (متطلب أبل UGC Guideline 1.2)
  static Future<void> showReportDialog(
    BuildContext context, {
    int? vehicleId,
    int? auctionId,
    int? reportedUserId,
    String targetLabel = 'هذا المحتوى',
  }) async {
    if (!await requireAuth(context, actionName: 'إرسال بلاغ')) return;
    if (!context.mounted) return;

    final List<String> reasons = [
      'إعلان مضلل أو احتيالي',
      'صور غير لائقة أو مخالفة',
      'بيانات أو سعر غير صحيح',
      'سلوك مسيء أو مضايقة',
    ];
    String selectedReason = reasons.first;
    final detailsController = TextEditingController();
    bool isSending = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.borderLight),
          ),
          title: Text('الإبلاغ عن $targetLabel', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('اختر سبب البلاغ:', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                const SizedBox(height: 8),
                ...reasons.map((r) => RadioListTile<String>(
                      value: r,
                      groupValue: selectedReason,
                      dense: true,
                      activeColor: AppColors.accent,
                      contentPadding: EdgeInsets.zero,
                      title: Text(r, style: const TextStyle(color: Colors.white, fontSize: 13)),
                      onChanged: (val) => setDialogState(() => selectedReason = val ?? reasons.first),
                    )),
                const SizedBox(height: 8),
                TextField(
                  controller: detailsController,
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'تفاصيل إضافية (اختياري)...',
                    hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                    filled: true,
                    fillColor: AppColors.surfaceLight,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: isSending
                  ? null
                  : () async {
                      setDialogState(() => isSending = true);
                      try {
                        await ApiClient.post('/reports', data: {
                          if (vehicleId != null) 'vehicle_id': vehicleId,
                          if (auctionId != null) 'auction_id': auctionId,
                          if (reportedUserId != null) 'reported_user_id': reportedUserId,
                          'reason': selectedReason,
                          if (detailsController.text.trim().isNotEmpty) 'details': detailsController.text.trim(),
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('شكراً لك، تم استلام بلاغك وسيتم مراجعته من فريق الأمان خلال 24 ساعة.'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isSending = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(extractErrorMessage(e)), backgroundColor: Colors.redAccent),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              child: isSending
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('إرسال البلاغ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    ).then((_) => detailsController.dispose());
  }

  /// حظر مستخدم مسيء (متطلب أبل UGC Guideline 1.2)
  static Future<bool> blockUser(BuildContext context, int userId, String userName) async {
    if (!await requireAuth(context, actionName: 'حظر المستخدم')) return false;
    if (!context.mounted) return false;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('حظر $userName؟', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text(
          'لن تظهر لك إعلانات هذا المستخدم أو رسائله بعد الحظر.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('تأكيد الحظر', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirm != true) return false;

    try {
      await ApiClient.post('/users/$userId/block');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم حظر $userName بنجاح'), backgroundColor: Colors.orange[800]),
        );
      }
      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(extractErrorMessage(e)), backgroundColor: Colors.redAccent),
        );
      }
      return false;
    }
  }

  /// فتح تطبيق الهاتف للاتصال بالرقم الحقيقي (محمي بتسجيل الدخول افتراضياً)
  static Future<void> callPhone(BuildContext context, String? phone, {bool requireLogin = true}) async {
    if (requireLogin) {
      final ok = await requireAuth(context, actionName: 'الاتصال بالمعلن');
      if (!ok || !context.mounted) return;
    }
    final clean = (phone ?? '').replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رقم الهاتف غير متوفر لهذا المعلن'), backgroundColor: Colors.orange),
      );
      return;
    }
    final uri = Uri(scheme: 'tel', path: clean);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('رقم الهاتف: $clean'), backgroundColor: Colors.blueGrey),
      );
    }
  }

  /// فتح محادثة واتساب حقيقية مع الرقم (محمي بتسجيل الدخول افتراضياً)
  static Future<void> openWhatsApp(BuildContext context, String? phone, {String message = '', bool requireLogin = true}) async {
    if (requireLogin) {
      final ok = await requireAuth(context, actionName: 'التواصل عبر واتساب');
      if (!ok || !context.mounted) return;
    }
    String clean = (phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رقم الواتساب غير متوفر'), backgroundColor: Colors.orange),
      );
      return;
    }
    if (clean.startsWith('09') && clean.length == 10) {
      clean = '218${clean.substring(1)}';
    } else if (clean.startsWith('0') && clean.length >= 9) {
      clean = '218${clean.substring(1)}';
    }
    final encodedMsg = Uri.encodeComponent(message);
    final uri = Uri.parse('https://wa.me/$clean${encodedMsg.isNotEmpty ? '?text=$encodedMsg' : ''}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح تطبيق واتساب على هذا الجهاز'), backgroundColor: Colors.redAccent),
      );
    }
  }

  /// فتح رابط ويب خارجي (سياسة الخصوصية / الشروط / معايير الأطفال)
  static Future<void> openWebUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر فتح الرابط: $url'), backgroundColor: Colors.redAccent),
      );
    }
  }

  /// مشاركة إعلان أو مزاد عبر تطبيقات الجهاز
  static Future<void> shareContent(String title, String details) async {
    await Share.share('$title\n$details\n\nعبر تطبيق CarMall 🚗');
  }

  /// اختيار حتى 15 صورة ورفعها بشكل متتابع مضمون الموثوقية على الاستضافة المشتركة مع تتبع التقدم
  static Future<List<String>> pickAndUploadImages(
    BuildContext context, {
    String folder = 'vehicles',
    int maxImages = 15,
    int alreadyUploadedCount = 0,
    void Function(int current, int total)? onProgress,
  }) async {
    final remaining = maxImages - alreadyUploadedCount;
    if (remaining <= 0) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('وصلت للحد الأقصى ($maxImages صورة)')),
        );
      }
      return [];
    }

    final List<XFile> picked = await _picker.pickMultiImage(
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (picked.isEmpty) return [];

    final filesToUpload = picked.take(remaining).toList();
    final List<String> uploadedUrls = [];

    for (int i = 0; i < filesToUpload.length; i++) {
      final xfile = filesToUpload[i];
      onProgress?.call(i + 1, filesToUpload.length);

      final formData = FormData.fromMap({
        'folder': folder,
        'image': await MultipartFile.fromFile(xfile.path, filename: xfile.name),
      });

      final res = await ApiClient.post(
        '/media/upload',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final urls = res.data['urls'];
        if (urls is List && urls.isNotEmpty) {
          uploadedUrls.addAll(urls.map((e) => e.toString()));
        }
      } else {
        throw Exception(extractErrorMessage(res, 'فشل رفع الصورة رقم ${i + 1}'));
      }
    }

    return uploadedUrls;
  }

  /// اختيار صورة واحدة (كاميرا أو معرض) للصورة الشخصية
  static Future<XFile?> pickSingleImage({ImageSource source = ImageSource.gallery}) async {
    return _picker.pickImage(source: source, imageQuality: 82, maxWidth: 1024);
  }
}
