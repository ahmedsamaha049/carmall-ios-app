import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_helpers.dart';
import '../../../core/utils/debouncer.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/widgets/app_shimmer.dart';
import 'dealer_details_screen.dart';

class DealersScreen extends StatefulWidget {
  const DealersScreen({super.key});

  @override
  State<DealersScreen> createState() => _DealersScreenState();
}

class _DealersScreenState extends State<DealersScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _debouncer = Debouncer(milliseconds: 400);
  List<dynamic> _showrooms = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchShowrooms();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  Future<void> _fetchShowrooms([String query = '']) async {
    try {
      final res = await ApiClient.get('/showrooms', queryParameters: {
        if (query.trim().isNotEmpty) 'search': query.trim(),
        'per_page': 50,
      });
      if (res.statusCode == 200 && res.data['data'] is List && mounted) {
        setState(() {
          _showrooms = List<dynamic>.from(res.data['data']);
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text('جميع المعارض', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1E232E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  onChanged: (val) => _debouncer.run(() => _fetchShowrooms(val)),
                  decoration: InputDecoration(
                    hintText: '...ابحث عن معرض',
                    hintStyle: const TextStyle(color: Colors.white54, fontSize: 14),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.white54),
                            onPressed: () {
                              _searchController.clear();
                              _fetchShowrooms('');
                            },
                          )
                        : const Icon(Icons.search, color: Colors.white54),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.85,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: 6,
                      itemBuilder: (_, __) => const ShimmerBox(width: double.infinity, height: 180, radius: 16),
                    )
                  : _showrooms.isEmpty
                      ? const Center(
                          child: Text('لا توجد معارض مطابقة للبحث', style: TextStyle(color: Colors.white54, fontSize: 15)),
                        )
                      : RefreshIndicator(
                          color: AppColors.accent,
                          onRefresh: () => _fetchShowrooms(_searchController.text),
                          child: GridView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.85,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                            ),
                            itemCount: _showrooms.length,
                            itemBuilder: (context, index) {
                              final item = Map<String, dynamic>.from(_showrooms[index]);
                              return _buildShowroomCard(context, item);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShowroomCard(BuildContext context, Map<String, dynamic> showroom) {
    final name = showroom['name']?.toString() ?? 'معرض سيارات';
    final logo = AppHelpers.resolveMediaUrl(showroom['logo_url'] ?? showroom['logo']);
    final vehiclesCount = showroom['vehicles_count'] ?? 0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DealerDetailsScreen(
              showroomId: showroom['id'],
              dealerName: name,
              dealerLogo: logo,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1E232E),
                border: Border.all(color: AppColors.accent.withOpacity(0.5)),
              ),
              child: ClipOval(
                child: logo.isNotEmpty
                    ? AppCachedImage(imageUrl: logo, width: 76, height: 76, fit: BoxFit.cover)
                    : const Icon(Icons.storefront_rounded, color: AppColors.accent, size: 34),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              name,
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text(
              '$vehiclesCount مركبة متاحة',
              style: const TextStyle(color: AppColors.accent, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
