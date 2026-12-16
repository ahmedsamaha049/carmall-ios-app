import 'dart:async';
import 'package:flutter/foundation.dart';

/// كابح طلبات البحث والإدخال (Debouncer)
/// يؤخر استدعاء الدالة حتى يتوقف المستخدم عن الكتابة لمدة معينة (مثل 400ms) لمنع إغراق السيرفر
class Debouncer {
  final int milliseconds;
  Timer? _timer;

  Debouncer({this.milliseconds = 400});

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), action);
  }

  void dispose() {
    _timer?.cancel();
  }
}

/// مانع النقر المتكرر (Throttler)
/// يمنع تنفيذ العمليات الحساسة (مثل أزرار الدفع والمزايدة) أكثر من مرة خلال فترة زمنية محددة
class Throttler {
  final int milliseconds;
  bool _isReady = true;
  Timer? _timer;

  Throttler({this.milliseconds = 1500});

  bool run(VoidCallback action) {
    if (!_isReady) return false;

    _isReady = false;
    action();

    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), () {
      _isReady = true;
    });

    return true;
  }

  void dispose() {
    _timer?.cancel();
    _isReady = true;
  }
}

