import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// 1. موجات الصوت الحية التفاعلية أسفل العنوان (Live Equalizer Spectrum)
class LiveAuctionTitleWave extends StatefulWidget {
  final String statusText;
  final bool isLive;

  const LiveAuctionTitleWave({
    super.key,
    this.statusText = 'بث مباشر حي ومزايدة فورية',
    this.isLive = true,
  });

  @override
  State<LiveAuctionTitleWave> createState() => _LiveAuctionTitleWaveState();
}

class _LiveAuctionTitleWaveState extends State<LiveAuctionTitleWave>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLive) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final val = _controller.value;
        return Container(
          margin: const EdgeInsets.only(top: 8, bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF141923),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.accent.withOpacity(0.25 + 0.15 * math.sin(val * 2 * math.pi)),
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // النقطة النبضية الحمراء / البرتقالية الحية
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.redAccent,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.redAccent.withOpacity(0.5 + 0.4 * math.sin(val * 2 * math.pi)),
                      blurRadius: 6,
                      spreadRadius: 1.5,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // شريط أمواج الصوت / التردد التفاعلي الراقي (Equalizer bars)
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(5, (index) {
                  // ارتفاع كل عمود يتذبذب بدوال جيبية متناغمة
                  final offset = index * 0.7;
                  final heightFactor = 0.35 + 0.65 * (0.5 + 0.5 * math.sin((val * 2 * math.pi) + offset));
                  final barHeight = 4.0 + (heightFactor * 10.0);

                  return Container(
                    width: 2.8,
                    height: barHeight,
                    margin: const EdgeInsets.symmetric(horizontal: 1.2),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          AppColors.accent,
                          index % 2 == 0 ? Colors.amberAccent : Colors.redAccent,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }),
              ),
              const SizedBox(width: 8),

              // النص التوضيحي الحي
              Flexible(
                child: Text(
                  widget.statusText,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 2. شعاع النبض الحي المتحرك أسفل الكارت (Live Card Bottom Shimmer Glow)
class LiveCardBottomGlow extends StatefulWidget {
  final bool isLive;

  const LiveCardBottomGlow({
    super.key,
    this.isLive = true,
  });

  @override
  State<LiveCardBottomGlow> createState() => _LiveCardBottomGlowState();
}

class _LiveCardBottomGlowState extends State<LiveCardBottomGlow>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLive) {
      return Container(
        height: 2,
        decoration: const BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(19)),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final val = _controller.value;
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(19)),
          child: Container(
            height: 3.5,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-1.5 + (val * 3.0), 0.0),
                end: Alignment(0.5 + (val * 3.0), 0.0),
                colors: const [
                  Colors.transparent,
                  AppColors.accent,
                  Colors.amberAccent,
                  Colors.redAccent,
                  Colors.transparent,
                ],
                stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accent.withOpacity(0.4),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 3. شريط مؤشر البث الحي أسفل العنوان في أعلى الصفحة (Live Stream Header Pill)
class LiveHeaderStreamPill extends StatefulWidget {
  final int liveCount;

  const LiveHeaderStreamPill({
    super.key,
    required this.liveCount,
  });

  @override
  State<LiveHeaderStreamPill> createState() => _LiveHeaderStreamPillState();
}

class _LiveHeaderStreamPillState extends State<LiveHeaderStreamPill>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final scale = 1.0 + (_pulseController.value * 0.05);
        final glowOpacity = 0.3 + (_pulseController.value * 0.3);

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF1B2332),
                AppColors.surfaceDark,
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.redAccent.withOpacity(glowOpacity),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.redAccent.withOpacity(0.12),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Row(
            children: [
              Transform.scale(
                scale: scale,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.redAccent,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.redAccent.withOpacity(0.7),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'مزادات مباشرة نشطة الآن',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${widget.liveCount} سيارات في الحلبة',
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 4. كارت وقت المزاد التفاعلي الراقي الذي تخرج منه الشرط التفاعلية بحركة مستمرة
class InteractiveAuctionCountdownTimerCard extends StatefulWidget {
  final Duration timeLeft;
  final String Function(Duration) formatDuration;

  const InteractiveAuctionCountdownTimerCard({
    super.key,
    required this.timeLeft,
    required this.formatDuration,
  });

  @override
  State<InteractiveAuctionCountdownTimerCard> createState() =>
      _InteractiveAuctionCountdownTimerCardState();
}

class _InteractiveAuctionCountdownTimerCardState
    extends State<InteractiveAuctionCountdownTimerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEnded = widget.timeLeft.inSeconds <= 0;

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        final val = _animController.value;
        final glowPulse = 0.5 + 0.5 * math.sin(val * 2 * math.pi);

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF141824),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isEnded
                  ? Colors.redAccent.withOpacity(0.6)
                  : AppColors.accent.withOpacity(0.45 + (glowPulse * 0.4)),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: isEnded
                    ? Colors.redAccent.withOpacity(0.15)
                    : AppColors.accent.withOpacity(0.12 + (glowPulse * 0.15)),
                blurRadius: 14,
                spreadRadius: 1,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // 1. أيقونة الساعة + العنوان
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isEnded
                                  ? Colors.red.withOpacity(0.2)
                                  : AppColors.accent.withOpacity(0.18),
                              border: Border.all(
                                color: isEnded
                                    ? Colors.redAccent.withOpacity(0.5)
                                    : AppColors.accent.withOpacity(0.4 + 0.3 * glowPulse),
                              ),
                            ),
                            child: Icon(
                              isEnded ? Icons.timer_off_outlined : Icons.timer_outlined,
                              color: isEnded ? Colors.redAccent : AppColors.accent,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isEnded ? 'انتهى وقت المزاد' : 'الوقت المتبقي لانتهاء المزاد:',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      // 2. الشرط التفاعلية الحية النابضة في المنتصف (Interactive Live Equalizer Bars)
                      if (!isEnded)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: List.generate(7, (idx) {
                              final offset = idx * 0.85;
                              final harmonic = 0.5 + 0.5 * math.sin((val * 2 * math.pi) + offset);
                              final barHeight = 6.0 + (harmonic * 14.0);

                              return Container(
                                width: 2.8,
                                height: barHeight,
                                margin: const EdgeInsets.symmetric(horizontal: 1.3),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2.5),
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      AppColors.accent,
                                      idx % 2 == 0 ? Colors.amberAccent : Colors.redAccent,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (idx % 2 == 0 ? Colors.amberAccent : AppColors.accent)
                                          .withOpacity(0.4),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ),
                        ),

                      // 3. مربع العداد الرقمي الأنيق
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isEnded
                              ? Colors.red.withOpacity(0.2)
                              : Colors.black.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isEnded
                                ? Colors.redAccent
                                : AppColors.accent.withOpacity(0.6 + 0.3 * glowPulse),
                            width: 1.1,
                          ),
                          boxShadow: [
                            if (!isEnded)
                              BoxShadow(
                                color: AppColors.accent.withOpacity(0.25 * glowPulse),
                                blurRadius: 8,
                              ),
                          ],
                        ),
                        child: Text(
                          isEnded ? '00:00:00' : widget.formatDuration(widget.timeLeft),
                          style: TextStyle(
                            color: isEnded ? Colors.redAccent : AppColors.accent,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.6,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 4. خروج الشرط التفاعلية المتحركة أسفل كارت الوقت (Flowing Dashes Stream Effect)
                if (!isEnded)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: SizedBox(
                      height: 3,
                      child: Row(
                        children: List.generate(24, (i) {
                          final phase = (i / 24.0) + (val);
                          final opacity = 0.2 + 0.8 * (0.5 + 0.5 * math.sin(phase * 2 * math.pi));

                          return Expanded(
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              height: 2.5,
                              decoration: BoxDecoration(
                                color: (i % 2 == 0 ? AppColors.accent : Colors.amberAccent)
                                    .withOpacity(opacity.clamp(0.15, 1.0)),
                                borderRadius: BorderRadius.circular(1.5),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}


