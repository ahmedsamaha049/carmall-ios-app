import 'dart:async';
import 'package:flutter/material.dart';

/// أداة موحدة لحساب وقت المزاد الحقيقي اعتماداً على ثواني السيرفر لتفادي اختلاف ساعة الهاتف
class AuctionTimeHelper {
  /// تحويل مدة بالثواني إلى صيغة HH:MM:SS أو "Xي HH:MM:SS"
  static String formatDuration(Duration duration) {
    if (duration.isNegative || duration.inSeconds <= 0) return '00:00:00';
    final days = duration.inDays;
    final hours = (duration.inHours % 24).toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    if (days > 0) {
      return '$daysي $hours:$minutes:$seconds';
    }
    return '$hours:$minutes:$seconds';
  }

  /// حساب الوقت المستهدف المحلي المثبّت على ثواني السيرفر (`remaining_seconds` أو `starts_in_seconds`)
  static Duration initialRemainingFromAuction(
    Map<String, dynamic> auction, {
    bool isUpcoming = false,
  }) {
    final key = isUpcoming ? 'starts_in_seconds' : 'remaining_seconds';
    final serverSec = auction[key];
    if (serverSec != null) {
      final parsed = int.tryParse(serverSec.toString());
      if (parsed != null) {
        return parsed > 0 ? Duration(seconds: parsed) : Duration.zero;
      }
    }

    // Fallback عند عدم توفر حقول السيرفر: حساب من starts_at / ends_at مع server_now إن وجد
    final targetRaw = isUpcoming ? auction['starts_at'] : auction['ends_at'];
    if (targetRaw == null) return Duration.zero;
    try {
      final target = DateTime.parse(targetRaw.toString());
      final ref = auction['server_now'] != null
          ? DateTime.parse(auction['server_now'].toString())
          : DateTime.now();
      final diff = target.difference(ref);
      return diff.isNegative ? Duration.zero : diff;
    } catch (_) {
      return Duration.zero;
    }
  }
}

/// عداد تنازلي معزول عالي الأداء (60/120fps) يتحرك كل ثانية دون إعادة بناء الشاشة الأب
class LiveAuctionCountdown extends StatefulWidget {
  final Duration initialDuration;
  final TextStyle style;
  final String finishedText;
  final String prefix;
  final VoidCallback? onFinished;

  const LiveAuctionCountdown({
    super.key,
    required this.initialDuration,
    required this.style,
    this.finishedText = 'انتهى المزاد',
    this.prefix = '',
    this.onFinished,
  });

  @override
  State<LiveAuctionCountdown> createState() => _LiveAuctionCountdownState();
}

class _LiveAuctionCountdownState extends State<LiveAuctionCountdown> {
  late DateTime _targetLocalTime;
  Timer? _timer;
  bool _firedFinished = false;

  @override
  void initState() {
    super.initState();
    _anchor(widget.initialDuration);
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant LiveAuctionCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.initialDuration.inSeconds - widget.initialDuration.inSeconds).abs() > 2) {
      _anchor(widget.initialDuration);
      _firedFinished = false;
      _startTimer();
    }
  }

  void _anchor(Duration d) {
    _targetLocalTime = DateTime.now().add(d.isNegative ? Duration.zero : d);
  }

  void _startTimer() {
    _timer?.cancel();
    if (_remaining().inSeconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final rem = _remaining();
      setState(() {});
      if (rem.inSeconds <= 0) {
        _timer?.cancel();
        if (!_firedFinished) {
          _firedFinished = true;
          widget.onFinished?.call();
        }
      }
    });
  }

  Duration _remaining() {
    final diff = _targetLocalTime.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rem = _remaining();
    if (rem.inSeconds <= 0) {
      return Text(widget.finishedText, style: widget.style);
    }
    return Text(
      '${widget.prefix}${AuctionTimeHelper.formatDuration(rem)}',
      style: widget.style,
    );
  }
}
