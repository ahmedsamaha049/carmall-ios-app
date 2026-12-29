import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// منظومة تحميل Shimmer عالمية خفيفة الأداء تمنع ظهور الشاشات الفارغة أثناء جلب البيانات
class AppShimmer extends StatefulWidget {
  final Widget child;
  const AppShimmer({super.key, required this.child});

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final slide = -1.0 + (2.0 * _controller.value);
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(slide - 0.6, -0.2),
              end: Alignment(slide + 0.6, 0.2),
              colors: const [
                Color(0xFF1A1F2C),
                Color(0xFF2B3447),
                Color(0xFF1A1F2C),
              ],
              stops: const [0.1, 0.5, 0.9],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// هيكل تحميل أفقي لكروت السيارات والمعارض
class HorizontalCardsShimmer extends StatelessWidget {
  final int count;
  final double cardWidth;
  final double cardHeight;

  const HorizontalCardsShimmer({
    super.key,
    this.count = 3,
    this.cardWidth = 210,
    this.cardHeight = 220,
  });

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SizedBox(
        height: cardHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: count,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (_, __) => Container(
            width: cardWidth,
            decoration: BoxDecoration(
              color: AppColors.surfaceDark,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: cardWidth, height: cardHeight * 0.58, radius: 16),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: cardWidth * 0.72, height: 14, radius: 6),
                      const SizedBox(height: 8),
                      ShimmerBox(width: cardWidth * 0.45, height: 12, radius: 6),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// هيكل تحميل عمودي للقوائم (الإعلانات / المزادات / المعارض)
class VerticalListShimmer extends StatelessWidget {
  final int count;
  final double itemHeight;

  const VerticalListShimmer({
    super.key,
    this.count = 5,
    this.itemHeight = 104,
  });

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, __) => Container(
          height: itemHeight,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceDark,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            children: [
              ShimmerBox(width: itemHeight - 16, height: itemHeight - 16, radius: 12),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(height: 14, radius: 6),
                    SizedBox(height: 10),
                    ShimmerBox(width: 120, height: 12, radius: 6),
                    SizedBox(height: 10),
                    ShimmerBox(width: 80, height: 10, radius: 6),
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
