import 'package:flutter/material.dart';
import 'app_cached_image.dart';

class BrandLogoWidget extends StatelessWidget {
  final String brandName;
  final String? logoUrl;
  final double size;

  const BrandLogoWidget({
    super.key,
    required this.brandName,
    this.logoUrl,
    this.size = 32,
  });

  static const Map<String, String> brandSlugMap = {
    // 1. Hyundai
    'هيونداي': 'hyundai',
    'هيوندای': 'hyundai',
    'hyundai': 'hyundai',

    // 2. Kia
    'كيا': 'kia',
    'kia': 'kia',

    // 3. Toyota
    'تويوتا': 'toyota',
    'toyota': 'toyota',

    // 4. Mercedes-Benz
    'مرسيدس': 'mercedes-benz',
    'مرسيدس بنز': 'mercedes-benz',
    'مرسيدس-بنز': 'mercedes-benz',
    'mercedes': 'mercedes-benz',
    'mercedes-benz': 'mercedes-benz',

    // 5. BMW
    'بي إم دبليو': 'bmw',
    'بي ام دبليو': 'bmw',
    'bmw': 'bmw',

    // 6. Nissan
    'نيسان': 'nissan',
    'nissan': 'nissan',

    // 7. Mitsubishi
    'ميتسوبيشي': 'mitsubishi',
    'mitsubishi': 'mitsubishi',

    // 8. Chevrolet
    'شفروليه': 'chevrolet',
    'شيفروليه': 'chevrolet',
    'chevrolet': 'chevrolet',
    'chevy': 'chevrolet',

    // 9. Ford
    'فورد': 'ford',
    'ford': 'ford',

    // 10. Jeep
    'جيب': 'jeep',
    'jeep': 'jeep',

    // 11. Peugeot
    'بيجو': 'peugeot',
    'peugeot': 'peugeot',

    // 12. Renault
    'رينو': 'renault',
    'renault': 'renault',

    // 13. Honda
    'هوندا': 'honda',
    'honda': 'honda',

    // 14. Mazda
    'مازدا': 'mazda',
    'mazda': 'mazda',

    // 15. Dodge
    'دودج': 'dodge',
    'dodge': 'dodge',

    // 16. GMC
    'جي إم سي': 'gmc',
    'جي ام سي': 'gmc',
    'جمس': 'gmc',
    'gmc': 'gmc',

    // 17. Lexus
    'لكزس': 'lexus',
    'lexus': 'lexus',

    // 18. Opel
    'أوبل': 'opel',
    'اوبل': 'opel',
    'opel': 'opel',

    // 19. Suzuki
    'سوزوكي': 'suzuki',
    'suzuki': 'suzuki',

    // 20. Audi
    'أودي': 'audi',
    'اودي': 'audi',
    'audi': 'audi',

    // 21. Fiat
    'فيات': 'fiat',
    'fiat': 'fiat',

    // 22. MG
    'إم جي': 'mg',
    'ام جي': 'mg',
    'mg': 'mg',

    // 23. Haval
    'هافال': 'haval',
    'haval': 'haval',

    // 24. Geely
    'جيلي': 'geely',
    'geely': 'geely',

    // 25. Great Wall
    'غريت وول': 'great-wall',
    'جريت وول': 'great-wall',
    'great-wall': 'great-wall',
    'great wall': 'great-wall',

    // 26. SsangYong
    'سانج يونغ': 'ssangyong',
    'سانغ يونغ': 'ssangyong',
    'سانج يونج': 'ssangyong',
    'ssangyong': 'ssangyong',
    'kgm': 'ssangyong',

    // 27. Ram
    'رام': 'ram',
    'ram': 'ram',

    // 28. Skoda
    'سكودا': 'skoda',
    'skoda': 'skoda',

    // 29. SEAT
    'سيات': 'seat',
    'seat': 'seat',

    // 30. Land Rover
    'لاند روفر': 'land-rover',
    'لاندروفر': 'land-rover',
    'land-rover': 'land-rover',
    'land rover': 'land-rover',

    // 31. Range Rover
    'رينج روفر': 'range-rover',
    'رنج روفر': 'range-rover',
    'range-rover': 'range-rover',
    'range rover': 'range-rover',

    // 32. Porsche
    'بورش': 'porsche',
    'بورشه': 'porsche',
    'porsche': 'porsche',

    // 33. Chrysler
    'كرايسلر': 'chrysler',
    'chrysler': 'chrysler',

    // 34. Cadillac
    'كاديلاك': 'cadillac',
    'cadillac': 'cadillac',

    // 35. Infiniti
    'إنفينيتي': 'infiniti',
    'انفينيتي': 'infiniti',
    'infiniti': 'infiniti',

    // 36. Subaru
    'سوبارو': 'subaru',
    'subaru': 'subaru',

    // 37. MINI
    'ميني': 'mini',
    'mini': 'mini',

    // 38. Mini Cooper
    'ميني كوبر': 'mini-cooper',
    'mini-cooper': 'mini-cooper',
    'mini cooper': 'mini-cooper',

    // 39. Hummer
    'هامر': 'hummer',
    'hummer': 'hummer',

    // 40. Lincoln
    'لنكولن': 'lincoln',
    'لينكولن': 'lincoln',
    'lincoln': 'lincoln',

    // 41. Jaguar
    'جاكوار': 'jaguar',
    'جاغوار': 'jaguar',
    'jaguar': 'jaguar',

    // 42. Genesis
    'جينيسيس': 'genesis',
    'جينسيس': 'genesis',
    'genesis': 'genesis',

    // 43. Alfa Romeo
    'ألفا روميو': 'alfa-romeo',
    'الفا روميو': 'alfa-romeo',
    'alfa-romeo': 'alfa-romeo',
    'alfa romeo': 'alfa-romeo',

    // 44. Smart
    'سمارت': 'smart',
    'smart': 'smart',

    // 45. Pontiac
    'بونتياك': 'pontiac',
    'pontiac': 'pontiac',

    // 46. DS
    'دي إس': 'ds',
    'دي اس': 'ds',
    'ds': 'ds',

    // 47. Tesla
    'تسلا': 'tesla',
    'تيسلا': 'tesla',
    'tesla': 'tesla',

    // 48. Maserati
    'مازيراتي': 'maserati',
    'maserati': 'maserati',

    // 49. Wuling
    'وولينغ': 'wuling',
    'وولينج': 'wuling',
    'wuling': 'wuling',

    // 50. Bentley
    'بنتلي': 'bentley',
    'bentley': 'bentley',

    // 51. Rolls-Royce
    'رولز رويس': 'rolls-royce',
    'رولز-رويس': 'rolls-royce',
    'rolls-royce': 'rolls-royce',
    'rolls royce': 'rolls-royce',

    // 52. Ferrari
    'فيراري': 'ferrari',
    'ferrari': 'ferrari',

    // 53. Lamborghini
    'لامبورغيني': 'lamborghini',
    'لامبرجيني': 'lamborghini',
    'lamborghini': 'lamborghini',

    // 54. Aston Martin
    'أستون مارتن': 'aston-martin',
    'استون مارتن': 'aston-martin',
    'aston-martin': 'aston-martin',
    'aston martin': 'aston-martin',

    // 55. McLaren
    'ماكلارين': 'mclaren',
    'mclaren': 'mclaren',

    // 56. Lotus
    'لوتس': 'lotus',
    'lotus': 'lotus',

    // 57. Luxeed
    'لوكسيد': 'luxeed',
    'luxeed': 'luxeed',

    // 58. Bugatti
    'بوغاتي': 'bugatti',
    'bugatti': 'bugatti',

    // 59. Hennessey
    'هينيسي': 'hennessey',
    'hennessey': 'hennessey',

    // 60. W Motors
    'دابليو موتورز': 'w-motors',
    'دبليو موتورز': 'w-motors',
    'w-motors': 'w-motors',
    'w motors': 'w-motors',

    // 61. Buick
    'بويك': 'buick',
    'buick': 'buick',

    // 62. BYD
    'بي واي دي': 'byd',
    'byd': 'byd',
  };

  @override
  Widget build(BuildContext context) {
    final slug = brandSlugMap[brandName.trim().toLowerCase()] ??
        brandSlugMap[brandName.trim()];

    // 1. Try local asset first if slug is known
    if (slug != null) {
      return Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(size * 0.25),
        ),
        child: Image.asset(
          'assets/images/brands/$slug.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => _buildNetworkOrFallback(),
        ),
      );
    }

    return _buildNetworkOrFallback();
  }

  Widget _buildNetworkOrFallback() {
    if (logoUrl != null && logoUrl!.isNotEmpty) {
      return Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(size * 0.25),
        ),
        child: AppCachedImage(
          imageUrl: logoUrl!,
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorWidget: _fallbackIcon(),
        ),
      );
    }
    return _fallbackIcon();
  }

  Widget _fallbackIcon() {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white10,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.directions_car, color: Colors.white54, size: size * 0.6),
    );
  }
}
