import 'package:flutter/material.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/auctions/screens/auctions_screen.dart';
import '../../features/rentals/screens/rentals_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/ads/screens/add_ad_screen.dart';
import '../../features/auctions/screens/add_auction_screen.dart';
import '../../features/rentals/screens/add_rental_screen.dart';
import '../theme/app_colors.dart';
import '../services/session_service.dart';
import '../services/settings_service.dart';
import '../localization/app_translations.dart';
import '../utils/app_helpers.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    AuctionsScreen(),
    RentalsScreen(),
    ProfileScreen(),
  ];

  Future<void> _showCreationActionSheet(BuildContext context) async {
    final ok = await AppHelpers.requireAuth(
      context,
      actionName: 'إضافة إعلان أو مزاد أو سيارة للإيجار',
    );
    if (!ok || !context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _CreationActionModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: Column(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: SessionService.isLoggedInNotifier,
            builder: (context, isLoggedIn, _) {
              if (isLoggedIn) return const SizedBox.shrink();
              return SafeArea(
                bottom: false,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.accent.withOpacity(0.45)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_person_rounded, color: AppColors.accent, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'تصفح كزائر • سجّل دخولك للمزايدة والتواصل',
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.pushNamed(context, '/login'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        child: const Text(
                          'تسجيل الدخول',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: _screens,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: ValueListenableBuilder<Locale>(
          valueListenable: SettingsService.localeNotifier,
          builder: (context, locale, _) {
            return Container(
              height: 68,
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.borderLight,
                  width: 1.0,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildNavItem(0, context.tr('nav_home'), Icons.home_outlined, Icons.home_rounded),
                    _buildNavItem(1, context.tr('nav_auctions'), Icons.gavel_outlined, Icons.gavel_rounded),
                    _buildCenterAddButton(context),
                    _buildNavItem(2, context.tr('nav_rentals'), Icons.car_rental_outlined, Icons.car_rental_rounded),
                    _buildNavItem(3, context.tr('nav_profile'), Icons.person_outline_rounded, Icons.person_rounded),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, String label, IconData unselectedIcon, IconData selectedIcon) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 62,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 3,
              width: isSelected ? 18 : 0,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 5),
            Icon(
              isSelected ? selectedIcon : unselectedIcon,
              color: isSelected ? AppColors.accent : Colors.white60,
              size: 23,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.accent : Colors.white60,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterAddButton(BuildContext context) {
    return GestureDetector(
      onTap: () => _showCreationActionSheet(context),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.18),
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            context.tr('nav_add'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _CreationActionModal extends StatefulWidget {
  const _CreationActionModal();

  @override
  State<_CreationActionModal> createState() => _CreationActionModalState();
}

class _CreationActionModalState extends State<_CreationActionModal> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 320),
      vsync: this,
    );
    _slideAnimation = CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(_slideAnimation),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        decoration: const BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: AppColors.borderLight, width: 1.2),
            left: BorderSide(color: AppColors.borderLight, width: 1.2),
            right: BorderSide(color: AppColors.borderLight, width: 1.2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag Handle
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('choose_addition_type'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('addition_subtitle'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 22),

            // Card 1: Add Car Sale Ad
            _buildCircularActionCard(
              title: context.tr('add_car_sale'),
              subtitle: context.tr('add_car_sale_desc'),
              imagePath: 'assets/images/actions/action_sale.jpg',
              icon: Icons.directions_car_filled_rounded,
              accentColor: AppColors.accent,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AddAdScreen()),
                );
              },
            ),

            const SizedBox(height: 12),

            // Card 2: Create Auction
            _buildCircularActionCard(
              title: context.tr('create_auction'),
              subtitle: context.tr('create_auction_desc'),
              imagePath: 'assets/images/actions/action_auction.jpg',
              icon: Icons.gavel_rounded,
              accentColor: const Color(0xFFFF453A),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AddAuctionScreen()),
                );
              },
            ),

            const SizedBox(height: 12),

            // Card 3: Add Rental Car
            _buildCircularActionCard(
              title: context.tr('add_rental'),
              subtitle: context.tr('add_rental_desc'),
              imagePath: 'assets/images/actions/action_rental.jpg',
              icon: Icons.key_rounded,
              accentColor: const Color(0xFF30D158),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AddRentalScreen()),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildCircularActionCard({
    required String title,
    required String subtitle,
    required String imagePath,
    required IconData icon,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        splashColor: accentColor.withOpacity(0.12),
        highlightColor: accentColor.withOpacity(0.06),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceDark,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.borderLight,
              width: 1.0,
            ),
          ),
          child: Row(
            children: [
              // Circular Image Frame
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accentColor.withOpacity(0.6),
                    width: 2.0,
                  ),
                ),
                child: ClipOval(
                  child: Image.asset(
                    imagePath,
                    width: 58,
                    height: 58,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: AppColors.surfaceLight,
                      child: Icon(icon, color: accentColor, size: 26),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Name and Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(icon, color: accentColor, size: 16),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Selection Action Indicator
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.borderLight,
                    width: 1.0,
                  ),
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white70,
                  size: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
