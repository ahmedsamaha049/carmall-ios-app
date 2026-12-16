import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../chat/screens/chat_screen.dart';

class AuctionResultScreen extends StatelessWidget {
  final Map<String, dynamic>? auction;
  const AuctionResultScreen({super.key, this.auction});

  @override
  Widget build(BuildContext context) {
    final a = auction ?? {};
    final vehicle = (a['vehicle'] as Map<String, dynamic>?) ?? {};
    final title = (vehicle['ad_title'] ?? '${vehicle['make'] ?? ''} ${vehicle['model'] ?? ''} ${vehicle['year'] ?? ''}').toString().trim();
    final finalPrice = double.tryParse((a['current_bid'] ?? a['highest_bid'] ?? 0).toString()) ?? 0.0;
    final deposit = double.tryParse((a['deposit_amount'] ?? 0).toString()) ?? 0.0;
    final fee = finalPrice * 0.02;
    final remaining = (finalPrice - deposit + fee).clamp(0.0, double.infinity);
    final seller = (a['seller'] as Map<String, dynamic>?) ?? {};
    final sellerName = (seller['name'] ?? vehicle['seller_name'] ?? 'البائع').toString();
    final sellerId = seller['id'] is int ? seller['id'] as int : int.tryParse(seller['id']?.toString() ?? '');
    final vehicleId = vehicle['id'] is int ? vehicle['id'] as int : int.tryParse(vehicle['id']?.toString() ?? '');

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('نتيجة المزاد', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.emoji_events, color: Colors.amber, size: 80),
            const SizedBox(height: 16),
            const Text(
              'تهانينا! لقد فزت بالمزاد',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              title.isNotEmpty ? title : 'تفاصيل السيارة الفائزة',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E232E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.accent.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  _buildSummaryRow('السعر النهائي للمزاد', '${finalPrice.toStringAsFixed(0)} د.ل'),
                  const Divider(color: Colors.white24, height: 24),
                  _buildSummaryRow('الضمان المحجوز (سيتم خصمه)', '- ${deposit.toStringAsFixed(0)} د.ل', color: Colors.green),
                  const Divider(color: Colors.white24, height: 24),
                  _buildSummaryRow('عمولة التطبيق (2%)', '+ ${fee.toStringAsFixed(0)} د.ل', color: Colors.orange),
                  const Divider(color: Colors.white24, height: 24),
                  _buildSummaryRow('المبلغ المتبقي للدفع', '${remaining.toStringAsFixed(0)} د.ل', isTotal: true),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'يرجى التواصل مع البائع لإتمام عملية الدفع والاستلام خلال 48 ساعة لتجنب فقدان الضمان.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                // Navigate to chat screen with seller
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChatScreen(
                      sellerName: sellerName,
                      sellerId: sellerId,
                      vehicleId: vehicleId,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text('قبول وتواصل مع البائع', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isTotal = false, Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isTotal ? Colors.white : Colors.white70,
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color ?? (isTotal ? AppColors.accent : Colors.white),
            fontSize: isTotal ? 18 : 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
