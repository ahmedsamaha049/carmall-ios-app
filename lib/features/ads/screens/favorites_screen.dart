import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/services/favorites_service.dart';
import '../../auctions/screens/auction_detail_screen.dart';
import '../../rentals/screens/rental_details_screen.dart';
import 'ad_details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'الإعلانات المفضلة',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          ValueListenableBuilder<List<Map<String, dynamic>>>(
            valueListenable: FavoritesService.favoritesNotifier,
            builder: (context, favorites, _) {
              if (favorites.isEmpty) return const SizedBox.shrink();
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.accent.withOpacity(0.4)),
                    ),
                    child: Text(
                      '${favorites.length} سيارة',
                      style: GoogleFonts.cairo(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: ValueListenableBuilder<List<Map<String, dynamic>>>(
        valueListenable: FavoritesService.favoritesNotifier,
        builder: (context, favorites, _) {
          if (favorites.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite_border_rounded,
                        color: AppColors.accent,
                        size: 48,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'قائمة المفضلة فارغة',
                      style: GoogleFonts.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'يمكنك حفظ عروض السيارات بالضغط على رمز القلب أثناء التصفح للرجوع إليها في أي وقت أو جلسة لاحقة.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: favorites.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = favorites[index];
              return _buildFavoriteCard(context, item, isDark);
            },
          );
        },
      ),
    );
  }

  Widget _buildFavoriteCard(BuildContext context, Map<String, dynamic> item, bool isDark) {
    final title = item['title'] ?? '${item['make']} ${item['model']}';
    final price = item['price']?.toString() ?? '0';
    final city = item['city'] ?? 'ليبيا';
    final year = item['year']?.toString() ?? '';
    final isAuction = item['is_auction'] == true;
    final image = item['image']?.toString() ?? '';

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderLight : AppColors.borderLightMode,
          width: 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          final id = item['id'];
          if (id != null) {
            final intId = int.tryParse(id.toString()) ?? 1;
            if (isAuction) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => AuctionDetailScreen(auction: item, auctionId: intId)),
              );
            } else if (item['is_for_rent'] == true) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => RentalDetailsScreen(carData: item),
                ),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AdDetailsScreen(vehicleId: intId, vehicleData: item),
                ),
              );
            }
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Image Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 100,
                  height: 85,
                  child: image.isNotEmpty
                      ? AppCachedImage(
                          imageUrl: image,
                          fit: BoxFit.cover,
                          showWatermark: true,
                          errorWidget: _buildPlaceholder(),
                        )
                      : _buildPlaceholder(),
                ),
              ),
              const SizedBox(width: 12),

              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (isAuction)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'مزاد حي',
                              style: GoogleFonts.cairo(
                                color: Colors.redAccent,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          city,
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                          ),
                        ),
                        if (year.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            '•  $year',
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$price د.ل',
                      style: GoogleFonts.cairo(
                        color: AppColors.accent,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),

              // Remove from Favorite Action
              IconButton(
                icon: const Icon(Icons.favorite_rounded, color: Colors.redAccent, size: 24),
                tooltip: 'إزالة من المفضلة',
                onPressed: () {
                  FavoritesService.removeFavorite(item['id']);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('تمت إزالة السيارة من المفضلة', style: GoogleFonts.cairo()),
                      duration: const Duration(seconds: 2),
                      backgroundColor: Colors.black87,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.black26,
      child: const Icon(Icons.directions_car_rounded, color: Colors.white24, size: 36),
    );
  }
}
