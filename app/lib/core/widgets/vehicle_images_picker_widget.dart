import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/app_helpers.dart';
import 'app_cached_image.dart';

/// ودجت موحد لاختيار ورفع حتى 15 صورة مع شريط تقدم حي وتعيين صورة الغلاف الرئيسية والعلامة المائية
class VehicleImagesPickerWidget extends StatefulWidget {
  final List<String> images;
  final String folder;
  final int maxImages;
  final ValueChanged<List<String>> onImagesChanged;

  const VehicleImagesPickerWidget({
    super.key,
    required this.images,
    required this.onImagesChanged,
    this.folder = 'vehicles',
    this.maxImages = 15,
  });

  @override
  State<VehicleImagesPickerWidget> createState() => _VehicleImagesPickerWidgetState();
}

class _VehicleImagesPickerWidgetState extends State<VehicleImagesPickerWidget> {
  bool _isUploading = false;
  int _uploadedCount = 0;
  int _totalToUpload = 0;

  Future<void> _pickAndUpload() async {
    setState(() {
      _isUploading = true;
      _uploadedCount = 0;
      _totalToUpload = 0;
    });

    try {
      final urls = await AppHelpers.pickAndUploadImages(
        context,
        folder: widget.folder,
        maxImages: widget.maxImages,
        alreadyUploadedCount: widget.images.length,
        onProgress: (current, total) {
          if (mounted) {
            setState(() {
              _uploadedCount = current;
              _totalToUpload = total;
            });
          }
        },
      );

      if (urls.isNotEmpty && mounted) {
        final updated = [...widget.images, ...urls].take(widget.maxImages).toList();
        widget.onImagesChanged(updated);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppHelpers.extractErrorMessage(e, 'فشل رفع الصور، تأكد من الاتصال بالإنترنت')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _uploadedCount = 0;
          _totalToUpload = 0;
        });
      }
    }
  }

  void _setAsCover(int index) {
    if (index <= 0 || index >= widget.images.length) return;
    final updated = List<String>.from(widget.images);
    final selected = updated.removeAt(index);
    updated.insert(0, selected);
    widget.onImagesChanged(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('★ تم تعيين الصورة كغلاف رئيسي للإعلان بنجاح'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _removeImage(int index) {
    final updated = List<String>.from(widget.images)..removeAt(index);
    widget.onImagesChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final progress = _totalToUpload > 0 ? (_uploadedCount / _totalToUpload) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: _isUploading ? null : _pickAndUpload,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.accent.withOpacity(0.45), width: 1.2),
            ),
            child: _isUploading
                ? Column(
                    children: [
                      LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.white12,
                        color: AppColors.accent,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _totalToUpload > 0
                            ? 'جاري رفع الصورة $_uploadedCount من $_totalToUpload...'
                            : 'جاري تجهيز الصور للرفع...',
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.bold),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_a_photo_rounded, size: 30, color: AppColors.accent),
                      const SizedBox(height: 8),
                      Text(
                        widget.images.isEmpty
                            ? 'اضغط لإضافة صور من جهازك (حتى ${widget.maxImages} صورة)'
                            : 'تم رفع ${widget.images.length} / ${widget.maxImages} صورة • اضغط لإضافة المزيد',
                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'اضغط على أي صورة لتعيينها كصورة رئيسية (غلاف الإعلان) ★',
                        style: TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                    ],
                  ),
          ),
        ),
        if (widget.images.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 102,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.images.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, idx) {
                final isCover = idx == 0;
                return GestureDetector(
                  onTap: () => _setAsCover(idx),
                  child: Container(
                    width: 102,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isCover ? Colors.amber : Colors.white24,
                        width: isCover ? 2.2 : 1.0,
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AppCachedImage(
                          imageUrl: widget.images[idx],
                          width: 102,
                          height: 102,
                          showWatermark: true,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        // زر الحذف
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => _removeImage(idx),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                              child: const Icon(Icons.close, color: Colors.white, size: 14),
                            ),
                          ),
                        ),
                        // شارة الغلاف الرئيسي أو زر التعيين كرئيسية
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              color: isCover ? Colors.amber.withOpacity(0.92) : Colors.black.withOpacity(0.7),
                              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(10)),
                            ),
                            child: Text(
                              isCover ? '★ رئيسية' : 'تعيين كغلاف',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isCover ? Colors.black : Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
