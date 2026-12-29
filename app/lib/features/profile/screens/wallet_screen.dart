import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_helpers.dart';
import 'wallet_deposit_screen.dart';

class WalletScreen extends StatefulWidget {
  final double initialBalance;
  const WalletScreen({super.key, this.initialBalance = 0.0});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  late double _balance;
  double _heldBalance = 0.0;
  bool _isLoading = true;
  List<Map<String, dynamic>> _transactions = [];

  @override
  void initState() {
    super.initState();
    _balance = widget.initialBalance;
    _fetchWallet();
  }

  Future<void> _fetchWallet() async {
    try {
      final res = await ApiClient.get('/wallet');
      if (res.statusCode == 200 && res.data['wallet'] != null && mounted) {
        final w = res.data['wallet'];
        final txs = (res.data['transactions'] as List?) ?? [];
        setState(() {
          _balance = double.tryParse((w['available_balance'] ?? w['balance'] ?? 0).toString()) ?? 0.0;
          _heldBalance = double.tryParse((w['held_balance'] ?? 0).toString()) ?? 0.0;
          _transactions = txs.map((e) {
            final m = Map<String, dynamic>.from(e as Map);
            return {
              'title': (m['description'] ?? m['title'] ?? m['type'] ?? 'معاملة مالية').toString(),
              'amount': double.tryParse((m['amount'] ?? 0).toString()) ?? 0.0,
              'date': (m['created_at'] ?? '').toString().split('T').first,
              'type': (m['type'] ?? 'deposit').toString(),
              'status': (m['status'] ?? 'مكتمل').toString(),
            };
          }).toList();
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
    if (mounted) setState(() => _isLoading = false);
  }

  void _showDepositDialog() {
    final amountController = TextEditingController(text: '1000');
    final referenceController = TextEditingController();
    final notesController = TextEditingController();
    String selectedMethod = 'تحويل بنكي';
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.borderLight, width: 1.0),
          ),
          title: const Text('طلب شحن رصيد المحفظة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'أدخل تفاصيل الحوالة البنكية أو الدفع المعتمد، وسيتم مراجعة الطلب وإضافة الرصيد لمحفظتك من قِبل الإدارة:',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    labelText: 'المبلغ المطلوب (د.ل)',
                    labelStyle: const TextStyle(color: Colors.white60, fontSize: 13),
                    filled: true,
                    fillColor: AppColors.surfaceLight,
                    suffixText: 'د.ل',
                    suffixStyle: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedMethod,
                  dropdownColor: AppColors.surfaceElevated,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5),
                  decoration: InputDecoration(
                    labelText: 'طريقة الدفع',
                    labelStyle: const TextStyle(color: Colors.white60, fontSize: 13),
                    filled: true,
                    fillColor: AppColors.surfaceLight,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'تحويل بنكي', child: Text('تحويل بنكي / مصرفي')),
                    DropdownMenuItem(value: 'بطاقة مصرفية', child: Text('بطاقة مصرفية محلية')),
                    DropdownMenuItem(value: 'إيداع نقدي بالمكتب', child: Text('إيداع نقدي في مقر الشركة')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedMethod = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: referenceController,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    labelText: 'رقم المرجع / الإيصال (اختياري)',
                    hintText: 'مثال: REF-982341',
                    hintStyle: const TextStyle(color: Colors.white30),
                    labelStyle: const TextStyle(color: Colors.white60, fontSize: 13),
                    filled: true,
                    fillColor: AppColors.surfaceLight,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5),
                  decoration: InputDecoration(
                    labelText: 'ملاحظات إضافية (اختياري)',
                    labelStyle: const TextStyle(color: Colors.white60, fontSize: 13),
                    filled: true,
                    fillColor: AppColors.surfaceLight,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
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
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final amt = double.tryParse(amountController.text.trim()) ?? 0;
                      if (amt <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('يرجى إدخال مبلغ صحيح'), backgroundColor: Colors.redAccent),
                        );
                        return;
                      }
                      setDialogState(() => isSubmitting = true);
                      try {
                        final res = await ApiClient.post('/wallet/deposit-request', data: {
                          'amount': amt,
                          'payment_method': selectedMethod,
                          if (referenceController.text.trim().isNotEmpty) 'reference_number': referenceController.text.trim(),
                          if (notesController.text.trim().isNotEmpty) 'notes': notesController.text.trim(),
                        });
                        if ((res.statusCode == 200 || res.statusCode == 201) && mounted) {
                          Navigator.pop(ctx);
                          await _fetchWallet();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(res.data['message']?.toString() ?? 'تم إرسال طلب شحن المحفظة للإدارة بنجاح'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        }
                      } catch (e) {
                        setDialogState(() => isSubmitting = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
              child: isSubmitting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('إرسال الطلب للمراجعة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    ).then((_) {
      amountController.dispose();
      referenceController.dispose();
      notesController.dispose();
    });
  }

  void _showWithdrawDialog() {
    final amountController = TextEditingController();
    final bankController = TextEditingController();
    bool isSubmitting = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.borderLight, width: 1.0),
          ),
          title: const Text('طلب سحب رصيد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: InputDecoration(
                  hintText: 'المبلغ المطلوب (د.ل)',
                  hintStyle: const TextStyle(color: Colors.white54),
                  filled: true,
                  fillColor: AppColors.surfaceLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bankController,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'رقم الحساب المصرفي / IBAN',
                  hintStyle: const TextStyle(color: Colors.white54),
                  filled: true,
                  fillColor: AppColors.surfaceLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final amt = double.tryParse(amountController.text.trim()) ?? 0;
                      final bank = bankController.text.trim();
                      if (amt <= 0 || bank.isEmpty) return;
                      setDialogState(() => isSubmitting = true);
                      try {
                        final res = await ApiClient.post('/wallet/withdraw', data: {'amount': amt, 'bank_account': bank});
                        if ((res.statusCode == 200 || res.statusCode == 201) && mounted) {
                          Navigator.pop(ctx);
                          await _fetchWallet();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم تسجيل طلب السحب بنجاح'), backgroundColor: Colors.green),
                            );
                          }
                        }
                      } catch (e) {
                        setDialogState(() => isSubmitting = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(AppHelpers.extractErrorMessage(e)), backgroundColor: Colors.redAccent),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
              child: isSubmitting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('إرسال الطلب', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    ).then((_) {
      amountController.dispose();
      bankController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: const Text('المحفظة المالية', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Balance Card (Flat & Bordered)
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.borderLight, width: 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'الرصيد المتاح بالمحفظة',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.green.withOpacity(0.4)),
                        ),
                        child: const Text('نشط وموثق', style: TextStyle(color: Colors.greenAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        _balance.toStringAsFixed(0),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'دينار ليبي (د.ل)',
                        style: TextStyle(color: AppColors.accent, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final refreshed = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(builder: (_) => const WalletDepositScreen()),
                            );
                            if (refreshed == true) {
                              _fetchWallet();
                            }
                          },
                          icon: const Icon(Icons.add_circle_outline, color: Colors.white, size: 18),
                          label: const Text('إيداع رصيد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _showWithdrawDialog,
                          icon: const Icon(Icons.arrow_downward_rounded, color: Colors.white, size: 18),
                          label: const Text('سحب رصيد', style: TextStyle(color: Colors.white)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.borderLight, width: 1.0),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Auction Insurance Status Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _heldBalance > 0 ? Colors.tealAccent.withOpacity(0.3) : AppColors.borderLight,
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.teal.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.verified_user_rounded, color: Colors.tealAccent, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الرصيد المحجوز لتأمين المزادات (${_heldBalance.toStringAsFixed(0)} د.ل)',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _heldBalance > 0
                              ? 'محجوز لتأمين مزاداتك الجارية ويُسترد عند الانتهاء'
                              : 'لا يوجد رصيد محجوز حالياً',
                          style: const TextStyle(color: Colors.white60, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Transactions Header
            const Text(
              'سجل المعاملات المالية',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // Transactions List
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator(color: AppColors.accent)),
              )
            else if (_transactions.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('لا توجد معاملات مالية مسجلة حتى الآن', style: TextStyle(color: Colors.white54))),
              )
            else
              ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _transactions.length,
              itemBuilder: (context, index) {
                final tx = _transactions[index];
                final isPositive = (tx['amount'] as double) > 0;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderLight, width: 1.0),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isPositive ? Colors.green.withOpacity(0.15) : Colors.red.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isPositive ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                          color: isPositive ? Colors.greenAccent : Colors.redAccent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tx['title'],
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tx['date'],
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${isPositive ? '+' : ''}${(tx['amount'] as double).toStringAsFixed(0)} د.ل',
                        style: TextStyle(
                          color: isPositive ? Colors.greenAccent : Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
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
