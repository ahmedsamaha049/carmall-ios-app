import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/widgets/success_feedback_dialog.dart';
import 'offer_chat_screen.dart';

class RequestOffersScreen extends StatefulWidget {
  final Map<String, dynamic> requestData;

  const RequestOffersScreen({super.key, required this.requestData});

  @override
  State<RequestOffersScreen> createState() => _RequestOffersScreenState();
}

class _RequestOffersScreenState extends State<RequestOffersScreen> {
  List<dynamic> _offers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchOffers();
  }

  Future<void> _fetchOffers() async {
    final requestId = widget.requestData['id'] ?? 1;
    try {
      final res = await ApiClient.get('/car-requests/$requestId/offers');
      if (res.statusCode == 200 && res.data['data'] != null && mounted) {
        setState(() {
          _offers = List<dynamic>.from(res.data['data']);
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _showSubmitOfferSheet() {
    final priceCtrl = TextEditingController();
    final yearCtrl = TextEditingController(text: '2023');
    final mileageCtrl = TextEditingController(text: '15,000 كم');
    final descCtrl = TextEditingController();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetContext, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'تقديم عرض على السيارة المطلوبة',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white60),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const Divider(color: AppColors.borderLight),
                    const SizedBox(height: 12),

                    // Price
                    TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.cairo(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'السعر المعروض (د.ل) *',
                        labelStyle: GoogleFonts.cairo(color: Colors.white70),
                        prefixIcon: const Icon(Icons.monetization_on_outlined, color: AppColors.accent),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Year & Mileage
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: yearCtrl,
                            keyboardType: TextInputType.number,
                            style: GoogleFonts.cairo(color: Colors.white),
                            decoration: InputDecoration(
                              labelText: 'سنة الصنع',
                              labelStyle: GoogleFonts.cairo(color: Colors.white70),
                              prefixIcon: const Icon(Icons.calendar_today_outlined, color: Colors.white54, size: 18),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: mileageCtrl,
                            style: GoogleFonts.cairo(color: Colors.white),
                            decoration: InputDecoration(
                              labelText: 'الممشى (كم)',
                              labelStyle: GoogleFonts.cairo(color: Colors.white70),
                              prefixIcon: const Icon(Icons.speed_rounded, color: Colors.white54, size: 18),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Description
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      style: GoogleFonts.cairo(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'مواصفات وحالة السيارة المعروضة *',
                        labelStyle: GoogleFonts.cairo(color: Colors.white70),
                        hintText: 'اذكر تفاصيل السيارة، الصبغ، الفحص الفني، والمميزات...',
                        hintStyle: GoogleFonts.cairo(color: Colors.white38, fontSize: 12),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Submit Button
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final price = double.tryParse(priceCtrl.text.trim());
                                if (price == null || descCtrl.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                                    const SnackBar(
                                      content: Text('يرجى كتابة السعر والمواصفات بشكل صحيح'),
                                      backgroundColor: Colors.redAccent,
                                    ),
                                  );
                                  return;
                                }

                                setModalState(() => isSubmitting = true);

                                final requestId = widget.requestData['id'] ?? 1;
                                final ok = await AppHelpers.requireAuth(context, actionName: 'تقديم عرض سعر');
                                if (!ok || !sheetContext.mounted) return;
                                try {
                                  await ApiClient.post('/car-requests/$requestId/offers', data: {
                                    'price': price,
                                    'year': int.tryParse(yearCtrl.text) ?? 2023,
                                    'mileage': mileageCtrl.text,
                                    'description': descCtrl.text.trim(),
                                  });
                                  if (mounted) {
                                    Navigator.pop(sheetContext);
                                    SuccessFeedbackDialog.show(
                                      context: context,
                                      title: 'تم تقديم عرضك بنجاح',
                                      message: 'تم إرسال عرضك وسعر السيارة ومواصفاتها إلى صاحب الطلب، وسيتم إشعاره للتواصل معك.',
                                      onConfirm: () => _fetchOffers(),
                                    );
                                  }
                                } catch (e) {
                                  setModalState(() => isSubmitting = false);
                                  if (sheetContext.mounted) {
                                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                                      SnackBar(
                                        content: Text(AppHelpers.extractErrorMessage(e, 'يجب تسجيل الدخول لتقديم عرض')),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
                        child: isSubmitting
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Text(
                                'تأكيد وإرسال العرض',
                                style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.requestData;
    final make = req['make'] ?? 'سيارة مطلوبة';
    final model = req['model'] ?? '';
    final budget = req['budget'] != null ? req['budget'].toString() : 'حسب الاتفاق';
    final city = req['city'] ?? 'طرابلس';
    final notes = req['notes'] ?? '';
    final requester = req['user_name'] ?? 'مشتري مهتم';

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceElevated,
        elevation: 0,
        title: Text(
          'عروض $make $model',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: AppColors.surfaceElevated,
          border: Border(top: BorderSide(color: AppColors.borderLight, width: 1)),
        ),
        child: SafeArea(
          child: ElevatedButton.icon(
            onPressed: _showSubmitOfferSheet,
            icon: const Icon(Icons.add_task_rounded, color: Colors.white),
            label: Text(
              'أضف عرضك على هذا الطلب الآن',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Request Header Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.accent.withOpacity(0.3), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.search_rounded, size: 14, color: AppColors.accent),
                            const SizedBox(width: 4),
                            Text(
                              'طلب سيارة للشراء',
                              style: GoogleFonts.cairo(
                                color: AppColors.accent,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'الميزانية: $budget د.ل',
                        style: GoogleFonts.cairo(
                          color: Colors.greenAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$make $model',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.person_outline, size: 14, color: Colors.white60),
                      const SizedBox(width: 4),
                      Text(
                        'صاحب الطلب: $requester',
                        style: GoogleFonts.cairo(color: Colors.white60, fontSize: 12),
                      ),
                      const SizedBox(width: 14),
                      const Icon(Icons.location_on_outlined, size: 14, color: Colors.white60),
                      const SizedBox(width: 4),
                      Text(
                        city,
                        style: GoogleFonts.cairo(color: Colors.white60, fontSize: 12),
                      ),
                    ],
                  ),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        notes,
                        style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12, height: 1.4),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Offers Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'العروض المقدمة (${_offers.length})',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'تواصل وشات فوري',
                  style: GoogleFonts.cairo(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Offers List
            if (_isLoading)
              const Center(child: Padding(
                padding: EdgeInsets.all(30),
                child: CircularProgressIndicator(color: AppColors.accent),
              ))
            else if (_offers.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight, width: 1),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.inbox_outlined, size: 48, color: Colors.white38),
                    const SizedBox(height: 12),
                    Text(
                      'لا توجد عروض مقدمة بعد',
                      style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'كن أول من يقدّم عرضاً مناسباً لصاحب الطلب واكسب فرصة البيع فوراً',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _offers.length,
                separatorBuilder: (ctx, i) => const SizedBox(height: 12),
                itemBuilder: (ctx, index) {
                  final offer = _offers[index];
                  final offerPrice = offer['price']?.toString() ?? '0';
                  final seller = offer['user_name'] ?? 'معرض سيارات معتمد';
                  final desc = offer['description'] ?? '';
                  final phone = offer['user_phone'] ?? '0912345678';
                  final year = offer['year']?.toString() ?? '';
                  final mileage = offer['mileage'] ?? '';

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderLight, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: AppColors.surfaceLight,
                                  child: const Icon(Icons.storefront_rounded, color: AppColors.accent, size: 18),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      seller,
                                      style: GoogleFonts.cairo(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    Text(
                                      '$year  •  $mileage',
                                      style: GoogleFonts.cairo(color: Colors.white54, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$offerPrice د.ل',
                                style: GoogleFonts.cairo(
                                  color: Colors.greenAccent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          desc,
                          style: GoogleFonts.cairo(
                            color: Colors.white70,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  final ok = await AppHelpers.requireAuth(context, actionName: 'مراسلة مقدم العرض');
                                  if (!ok || !context.mounted) return;
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (ctx) => OfferChatScreen(
                                        offerId: offer['id'] ?? 1,
                                        offerTitle: '$make $model',
                                        otherPartyName: seller,
                                        otherPartyPhone: phone,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white, size: 16),
                                label: Text(
                                  'تواصل وشات فوري',
                                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12.5),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accent,
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => AppHelpers.callPhone(context, phone),
                              icon: const Icon(Icons.phone_outlined, color: Colors.greenAccent, size: 16),
                              label: Text(
                                'اتصال',
                                style: GoogleFonts.cairo(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 12.5),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.greenAccent, width: 1),
                                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
