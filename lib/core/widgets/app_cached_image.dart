import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../utils/app_helpers.dart';

/// ودجت موحد لعرض الصور مع تأثير Shimmer أثناء التحميل وعلامة المنصة الشفافة اختيارياً
class AppCachedImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;
  final Widget? errorWidget;
  final int memCacheWidth;
  final bool showWatermark;
  final double watermarkOpacity;

  const AppCachedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
    this.memCacheWidth = 720,
    this.showWatermark = false,
    this.watermarkOpacity = 0.30,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = AppHelpers.resolveMediaUrl(imageUrl);
    if (resolved.isEmpty) {
      return _buildFallback();
    }

    Widget image;
    if (resolved.startsWith('assets/')) {
      image = Image.asset(
        resolved,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => errorWidget ?? _buildFallback(),
      );
    } else {
      image = CachedNetworkImage(
        imageUrl: resolved,
        httpHeaders: resolved.contains('ngrok') ? const {'ngrok-skip-browser-warning': 'true'} : null,
        width: width,
        height: height,
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 280),
        fadeOutDuration: const Duration(milliseconds: 120),
        memCacheWidth: (width != null && width!.isFinite && width! < 200)
            ? (width! * 2).toInt()
            : memCacheWidth,
        placeholder: (context, url) =>
            placeholder ?? _ImageShimmerPlaceholder(width: width, height: height),
        errorWidget: (context, url, error) => errorWidget ?? _buildFallback(),
      );
    }

    Widget content = image;
    if (showWatermark) {
      final double wmSize = (width != null && width!.isFinite && width! < 120) ? 24.0 : 42.0;
      content = Stack(
        fit: StackFit.passthrough,
        children: [
          image,
          Positioned(
            bottom: 8,
            right: 10,
            child: IgnorePointer(
              child: Opacity(
                opacity: watermarkOpacity,
                child: Image.asset(
                  'assets/logo.png',
                  width: wmSize,
                  height: wmSize,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: content,
      );
    }

    return content;
  }

  Widget _buildFallback() {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.12),
        borderRadius: borderRadius,
      ),
      child: Center(
        child: Icon(
          Icons.directions_car_filled_outlined,
          color: Colors.grey.withOpacity(0.4),
          size: (width != null && width! < 60) ? 20 : 36,
        ),
      ),
    );
  }
}

class _ImageShimmerPlaceholder extends StatefulWidget {
  final double? width;
  final double? height;
  const _ImageShimmerPlaceholder({this.width, this.height});

  @override
  State<_ImageShimmerPlaceholder> createState() => _ImageShimmerPlaceholderState();
}

class _ImageShimmerPlaceholderState extends State<_ImageShimmerPlaceholder> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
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
      builder: (context, _) {
        final v = _controller.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1.5 + v * 3.0, -0.3),
              end: Alignment(-0.5 + v * 3.0, 0.3),
              colors: const [
                Color(0xFF151924),
                Color(0xFF232A3B),
                Color(0xFF151924),
              ],
            ),
          ),
          child: Center(
            child: Icon(
              Icons.directions_car_outlined,
              color: Colors.white.withOpacity(0.12),
              size: (widget.width != null && widget.width! < 80) ? 20 : 30,
            ),
          ),
        );
      },
    );
  }
}
