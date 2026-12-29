import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_helpers.dart';

/// صفحة مخصصة لاستلام طلبات شحن المحفظة عبر مصرف الوحدة مع رفع صورة الإيصال والنسخ السريع وأنيميشن Lottie (Item 15)
class WalletDepositScreen extends StatefulWidget {
  const WalletDepositScreen({super.key});

  @override
  State<WalletDepositScreen> createState() => _WalletDepositScreenState();
}

class _WalletDepositScreenState extends State<WalletDepositScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  XFile? _receiptFile;
  bool _isSubmitting = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    SettingsService.fetchRemoteSettings();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _copy(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم نسخ $label بنجاح'),
        backgroundColor: Colors.green[700],
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickReceipt(ImageSource source) async {
    final file = await AppHelpers.pickSingleImage(source: source);
    if (file != null && mounted) {
      setState(() => _receiptFile = file);
    }
  }

  Future<void> _submitDeposit() async {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amount < 50) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إدخال مبلغ لا يقل عن 50 د.ل'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    if (_receiptFile == null && _referenceController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى رفع صورة إيصال التحويل أو كتابة رقم المرجع'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final map = <String, dynamic>{
        'amount': amount,
        'payment_method': '${SettingsService.bankNameNotifier.value} - تحويل بنكي',
        if (_referenceController.text.trim().isNotEmpty)
          'reference_number': _referenceController.text.trim(),
        if (_notesController.text.trim().isNotEmpty)
          'notes': _notesController.text.trim(),
      };
      if (_receiptFile != null) {
        map['receipt_image'] = await MultipartFile.fromFile(
          _receiptFile!.path,
          filename: _receiptFile!.name,
        );
      }

      final res = await ApiClient.post(
        '/wallet/deposit-request',
        data: FormData.fromMap(map),
      );

      if ((res.statusCode == 200 || res.statusCode == 201) && mounted) {
        setState(() {
          _isSubmitting = false;
          _submitted = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppHelpers.extractErrorMessage(e, 'تعذر إرسال طلب الإيداع، حاول مجدداً')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted) {
      return Scaffold(
        backgroundColor: AppColors.backgroundDark,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Lottie.network(
                    'https://assets9.lottiefiles.com/packages/lf20_lk80fpsm.json',
                    width: 190,
                    height: 190,
                    repeat: false,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.greenAccent,
                      size: 96,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'تم استلام طلب التحويل بنجاح',
                    style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'سيتم مراجعة إيصال التحويل من قِبل الإدارة وإضافة الرصيد إلى محفظتك خلال وقت قصير.',
                    style: TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.6),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text(
                      'العودة إلى المحفظة',
                      style: TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: const Text('شحن المحفظة - مصرف الوحدة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // بطاقة بيانات الحساب المصرفي مع أزرار النسخ السريع
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A2538), Color(0xFF101724)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.accent.withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.account_balance_rounded, color: AppColors.accent, size: 24),
                      ),
                      const SizedBox(width: 12),
                      ValueListenableBuilder<String>(
                        valueListenable: SettingsService.bankNameNotifier,
                        builder: (_, bankName, __) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(bankName, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            const Text('الحساب الرسمي لاستلام طلبات الشحن', style: TextStyle(color: Colors.white60, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<String>(
                    valueListenable: SettingsService.bankAccountNotifier,
                    builder: (_, accountNo, __) => _buildCopyRow(
                      label: 'رقم الحساب',
                      value: accountNo,
                      onCopy: () => _copy('رقم الحساب', accountNo),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ValueListenableBuilder<String>(
                    valueListenable: SettingsService.bankIbanNotifier,
                    builder: (_, iban, __) => _buildCopyRow(
                      label: 'IBAN',
                      value: iban,
                      onCopy: () => _copy('رقم الآيبان (IBAN)', iban),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // المبلغ
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                labelText: 'المبلغ المحوّل (د.ل)',
                labelStyle: const TextStyle(color: Colors.white70, fontSize: 13.5),
                suffixText: 'د.ل',
                suffixStyle: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
                filled: true,
                fillColor: AppColors.surfaceDark,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.borderLight)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.borderLight)),
              ),
            ),
            const SizedBox(height: 14),

            // رقم المرجع (اختياري مع الصورة)
            TextField(
              controller: _referenceController,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'رقم العملية / الإيصال (اختياري عند رفع الصورة)',
                labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
                filled: true,
                fillColor: AppColors.surfaceDark,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.borderLight)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.borderLight)),
              ),
            ),
            const SizedBox(height: 14),

            // رفع صورة الإيصال
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _receiptFile != null ? Colors.greenAccent.withOpacity(0.6) : AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.receipt_long_rounded, color: AppColors.accent, size: 20),
                      SizedBox(width: 8),
                      Text('صورة إيصال التحويل أو لقطة الشاشة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_receiptFile != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(_receiptFile!.path),
                        height: 170,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickReceipt(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, color: AppColors.accent, size: 18),
                          label: const Text('من المعرض', style: TextStyle(color: Colors.white, fontSize: 13)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.borderLight),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickReceipt(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined, color: AppColors.accent, size: 18),
                          label: const Text('تصوير الإيصال', style: TextStyle(color: Colors.white, fontSize: 13)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.borderLight),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            TextField(
              controller: _notesController,
              maxLines: 2,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              decoration: InputDecoration(
                labelText: 'ملاحظات إضافية للإدارة (اختياري)',
                labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
                filled: true,
                fillColor: AppColors.surfaceDark,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.borderLight)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.borderLight)),
              ),
            ),

            const SizedBox(height: 22),

            ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _submitDeposit,
              icon: _isSubmitting
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send_rounded, color: Colors.white),
              label: Text(
                _isSubmitting ? 'جاري الإرسال...' : 'تأكيد وإرسال طلب الشحن',
                style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCopyRow({required String label, required String value, required VoidCallback onCopy}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 2),
                SelectableText(
                  value,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.4),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCopy,
            icon: const Icon(Icons.copy_rounded, color: AppColors.accent, size: 20),
            tooltip: 'نسخ $label',
          ),
        ],
      ),
    );
  }
}
