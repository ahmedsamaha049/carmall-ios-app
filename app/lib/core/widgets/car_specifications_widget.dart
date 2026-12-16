import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class CarSpecificationsWidget extends StatefulWidget {
  final Map<String, dynamic> vehicle;

  const CarSpecificationsWidget({super.key, required this.vehicle});

  @override
  State<CarSpecificationsWidget> createState() => _CarSpecificationsWidgetState();
}

class _CarSpecificationsWidgetState extends State<CarSpecificationsWidget> {
  String _activeFeaturesTab = 'التقنية'; // التقنية, الخارجية, الداخلية

  @override
  Widget build(BuildContext context) {
    final techFeatures = List<String>.from(widget.vehicle['technical_features'] ?? []);
    final extFeatures = List<String>.from(widget.vehicle['external_features'] ?? []);
    final intFeatures = List<String>.from(widget.vehicle['internal_features'] ?? []);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('المواصفات الفنية', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _buildSpecsGrid(),
        const SizedBox(height: 32),
        const Text('المميزات', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _buildFeaturesSection(techFeatures, extFeatures, intFeatures),
      ],
    );
  }

  Widget _buildSpecsGrid() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF151923),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = (constraints.maxWidth - 16) / 2; // 16 is spacing
          return Wrap(
            spacing: 16,
            runSpacing: 20,
            children: [
              _buildSpecItem('النوع', widget.vehicle['make'], Icons.directions_car, itemWidth),
              _buildSpecItem('الموديل', widget.vehicle['model'], Icons.info_outline, itemWidth),
              _buildSpecItem('سنة الصنع', widget.vehicle['year']?.toString(), Icons.calendar_today, itemWidth),
              _buildSpecItem('الحالة', widget.vehicle['condition'], Icons.check_circle_outline, itemWidth),
              _buildSpecItem('نوع الهيكل', widget.vehicle['body_type'], Icons.category, itemWidth),
              _buildSpecItem('اللون الخارجي', widget.vehicle['exterior_color'], Icons.color_lens, itemWidth),
              _buildSpecItem('اللون الداخلي', widget.vehicle['interior_color'], Icons.format_paint, itemWidth),
              _buildSpecItem('سعة المحرك', widget.vehicle['engine_capacity'], Icons.engineering, itemWidth),
              _buildSpecItem('المسافة', widget.vehicle['mileage'] != null ? '${widget.vehicle['mileage']} كم' : null, Icons.speed, itemWidth),
              _buildSpecItem('الوقود', widget.vehicle['fuel_type'], Icons.local_gas_station, itemWidth),
              _buildSpecItem('ناقل الحركة', widget.vehicle['transmission'], Icons.settings, itemWidth),
              _buildSpecItem('الترخيص', widget.vehicle['license_status'], Icons.assignment, itemWidth),
            ],
          );
        }
      ),
    );
  }

  Widget _buildSpecItem(String label, String? value, IconData icon, double width) {
    return SizedBox(
      width: width,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.backgroundDark,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF1E293B)),
            ),
            child: Icon(icon, color: AppColors.accent, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 2),
                Text(value ?? '-', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesSection(List<String> tech, List<String> ext, List<String> intl) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF151923),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      child: Column(
        children: [
          // Tabs
          Row(
            children: [
              _buildFeatureTab('التقنية', tech.length),
              _buildFeatureTab('الخارجية', ext.length),
              _buildFeatureTab('الداخلية', intl.length),
            ],
          ),
          const Divider(height: 1, color: Color(0xFF1E293B)),
          
          // Features List
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildFeaturesList(
              _activeFeaturesTab == 'التقنية' ? tech : 
              _activeFeaturesTab == 'الخارجية' ? ext : intl
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureTab(String title, int count) {
    final isActive = _activeFeaturesTab == title;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _activeFeaturesTab = title),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isActive ? AppColors.accent : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Column(
            children: [
              Text(
                title,
                style: TextStyle(
                  color: isActive ? AppColors.accent : Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '($count)',
                style: TextStyle(
                  color: isActive ? AppColors.accent : Colors.white54,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturesList(List<String> features) {
    if (features.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24.0),
        child: Center(child: Text('لا توجد مميزات مضافة', style: TextStyle(color: Colors.white54))),
      );
    }
    
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 16) / 2;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: features.map((feature) => SizedBox(
            width: itemWidth,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle, color: AppColors.accent, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(feature, style: const TextStyle(color: Colors.white, fontSize: 13))),
              ],
            ),
          )).toList(),
        );
      }
    );
  }
}
