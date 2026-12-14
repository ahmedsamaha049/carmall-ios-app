import 'package:flutter/material.dart';
import '../services/settings_service.dart';

class AppTranslations {
  static const Map<String, Map<String, String>> _localizedValues = {
    'ar': {
      // Bottom Navigation
      'nav_home': 'الرئيسية',
      'nav_auctions': 'المزادات',
      'nav_add': 'إضافة',
      'nav_rentals': 'التأجير',
      'nav_profile': 'حسابي',

      // Creation Action Sheet
      'choose_addition_type': 'اختر نوع الإضافة',
      'addition_subtitle': 'حدد ما ترغب في نشره على منصة كار مول بكل سهولة',
      'add_car_sale': 'إضافة إعلان بيع سيارة',
      'add_car_sale_desc': 'اعرض سيارتك للبيع المباشر لآلاف المشترين والمعارض',
      'create_auction': 'إنشاء مزاد جديد',
      'create_auction_desc': 'ابدأ مزاداً علنياً مباشراً وتنافسياً لأفضل سعر',
      'add_rental': 'إضافة سيارة للإيجار',
      'add_rental_desc': 'أضف مركبتك لأسطول التأجير اليومي أو الشهري بسهولة',

      // Profile Screen
      'my_account': 'حسابي',
      'verified_personal_account': 'حساب فردي موثق',
      'verified_showroom_account': 'معرض سيارات معتمد',
      'wallet': 'المحفظة',
      'my_auctions': 'مزاداتي',
      'my_ads': 'إعلاناتي',
      'upgrade_packages': 'باقات الترقية',
      'individual_packages_desc': 'فضية • ذهبية • سوبر ذهب',
      'showroom_packages_desc': 'معارض فضية • ذهبية • VIP',
      'view_packages': 'عرض الباقات',
      'preferences_and_appearance': 'التفضيلات والمظهر',
      'favorites': 'المفضلة وقائمة الرغبات',
      'view_saved_cars': 'عرض السيارات التي قمت بحفظها',
      'country_and_currency': 'الدولة والعملة',
      'app_language': 'لغة التطبيق',
      'arabic': 'العربية',
      'english': 'English',
      'dark_mode': 'الوضع الليلي (Dark Mode)',
      'enabled': 'مفعل',
      'disabled': 'معطل',
      'notifications': 'الإشعارات والتنبيهات',
      'view_instant_notifications': 'متابعة العروض والإشعارات الفورية',
      'security_and_login': 'الأمان وتسجيل الدخول',
      'two_factor_auth': 'المصادقة الثنائية (2FA)',
      'protect_account': 'حماية إضافية لحسابك عند تسجيل الدخول',
      'support_and_terms': 'المساعدة والشروط',
      'terms_and_conditions': 'الشروط والأحكام والسياسات',
      'read_legal_policies': 'الاطلاع على سياسة الاستخدام والخصوصية',
      'contact_support': 'تواصل مع الدعم الفني',
      'team_ready_to_help': 'فريق الدعم الفني جاهز لمساعدتك 24/7',
      'sign_out': 'تسجيل الخروج',
      'sign_out_confirm_title': 'تسجيل الخروج',
      'sign_out_confirm_desc': 'هل أنت متأكد من رغبتك في تسجيل الخروج من التطبيق؟',
      'cancel': 'إلغاء',
      'confirm': 'تأكيد',

      // Packages Screen
      'subscription_packages': 'باقات الاشتراك والترقية',
      'individual_plans': 'باقات الأفراد',
      'showroom_plans': 'باقات المعارض',
      'upgrade_now': 'ترقية الاشتراك الآن',
      'monthly': '/ شهرياً',
      'days_sub': 'اشتراك {days} يوماً',
      'current_plan': 'باقتك الحالية',
      'subscribed_successfully': 'تم الاشتراك في الباقة بنجاح!',
      'insufficient_wallet_balance': 'رصيد المحفظة غير كافٍ، يرجى شحن المحفظة أولاً',

      // Auction Screen & Live Room
      'live_auctions': 'المزادات المباشرة',
      'upcoming_auctions': 'المزادات القادمة',
      'completed_auctions': 'المزادات المنتهية',
      'live_now': 'مباشر الآن',
      'starts_soon': 'يبدأ قريباً',
      'current_highest_bid': 'أعلى مزايدة حالية (المتصدر)',
      'minimum_step': 'أدنى رفعة مسموحة',
      'you_are_top_bidder': 'أنت المتصدر حالياً! حافظ على عرضك حتى انتهاء العداد',
      'outbid_warning': 'تم كسر سومتك! ارفع السعر لاستعادة الصدارة',
      'deposit_paid': 'تأمينك: {amount} {currency}',
      'pay_deposit_to_bid': 'سداد تأمين دخول المزاد للمزايدة المباشرة',
      'deposit_requirement_desc': 'يجب دفع تأمين {amount} {currency} للمشاركة في المزايدات الحية لضمان الجدية.',
      'pay_deposit_now': 'تأكيد خصم التأمين والمشاركة فوراً',
      'seller_dashboard': 'لوحة تحكم صاحب المزاد (البائع)',
      'seller_cannot_bid': 'المزايدة مقفلة للبائع',
      'accept_highest_bid_and_sell': 'قبول أعلى عرض وترسية المزاد',
      'bids_history': 'سجل السومات السابقة (بدون ازدحام)',
      'custom_bid': 'مزايدة بمبلغ مخصص',
      'bid_success_message': 'تم تسجيل مزايدتك بنجاح بقيمة {amount} {currency}',
      'spectator_role': 'مشاهد',
      'active_bidder_role': 'مزايد نشط',
      'seller_role': 'صاحب المزاد',
      'bids_count': '{count} عروض مسجلة',
      'auction_ended': 'المزاد منتهي',
      'time_left': 'الوقت المتبقي',

      // Car Ads & Vehicles
      'all_vehicles': 'جميع السيارات',
      'search_placeholder': 'ابحث عن سيارة، ماركة، أو موديل...',
      'car_details': 'تفاصيل السيارة',
      'specifications': 'المواصفات الفنية',
      'price': 'السعر',
      'mileage': 'الممشى',
      'year': 'سنة الصنع',
      'city': 'المدينة',
      'condition': 'الحالة',
      'transmission': 'ناقل الحركة',
      'fuel_type': 'نوع الوقود',
      'contact_seller': 'تواصل مع البائع',
      'call': 'اتصال',
      'chat': 'محادثة',
      'add_to_favorites': 'إضافة للمفضلة',
      'remove_from_favorites': 'إزالة من المفضلة',

      // Common / General
      'currency': 'د.ل',
      'loading': 'جاري التحميل...',
      'error_occurred': 'حدث خطأ، يرجى المحاولة مرة أخرى',
      'no_data_available': 'لا توجد بيانات متاحة حالياً',
      'network_error': 'تعذر الاتصال بالخادم، تحقق من اتصالك',
      'success': 'تم بنجاح',
    },
    'en': {
      // Bottom Navigation
      'nav_home': 'Home',
      'nav_auctions': 'Auctions',
      'nav_add': 'Add',
      'nav_rentals': 'Rentals',
      'nav_profile': 'Profile',

      // Creation Action Sheet
      'choose_addition_type': 'Choose Listing Type',
      'addition_subtitle': 'Easily publish vehicles and auctions on CarMall',
      'add_car_sale': 'List Car for Sale',
      'add_car_sale_desc': 'Sell directly to thousands of buyers and showrooms',
      'create_auction': 'Create Live Auction',
      'create_auction_desc': 'Start a competitive real-time auction for the best price',
      'add_rental': 'List Rental Car',
      'add_rental_desc': 'Add your car to the daily or monthly rental fleet',

      // Profile Screen
      'my_account': 'My Profile',
      'verified_personal_account': 'Verified Individual Account',
      'verified_showroom_account': 'Certified Showroom Account',
      'wallet': 'Wallet',
      'my_auctions': 'My Auctions',
      'my_ads': 'My Listings',
      'upgrade_packages': 'Upgrade Packages',
      'individual_packages_desc': 'Silver • Gold • Super Gold',
      'showroom_packages_desc': 'Showroom Silver • Gold • VIP',
      'view_packages': 'View Packages',
      'preferences_and_appearance': 'Preferences & Appearance',
      'favorites': 'Saved Wishlist',
      'view_saved_cars': 'View cars you have saved',
      'country_and_currency': 'Country & Currency',
      'app_language': 'App Language',
      'arabic': 'العربية',
      'english': 'English',
      'dark_mode': 'Dark Mode',
      'enabled': 'Enabled',
      'disabled': 'Disabled',
      'notifications': 'Notifications',
      'view_instant_notifications': 'Stay updated with offers and instant alerts',
      'security_and_login': 'Security & Login',
      'two_factor_auth': 'Two-Factor Authentication (2FA)',
      'protect_account': 'Extra security layer for your account',
      'support_and_terms': 'Help & Policies',
      'terms_and_conditions': 'Terms & Conditions',
      'read_legal_policies': 'Read privacy policy and usage rules',
      'contact_support': 'Contact Support',
      'team_ready_to_help': 'Customer care team available 24/7',
      'sign_out': 'Sign Out',
      'sign_out_confirm_title': 'Sign Out',
      'sign_out_confirm_desc': 'Are you sure you want to sign out from CarMall?',
      'cancel': 'Cancel',
      'confirm': 'Confirm',

      // Packages Screen
      'subscription_packages': 'Subscription & Upgrade Plans',
      'individual_plans': 'Individual Plans',
      'showroom_plans': 'Showroom Plans',
      'upgrade_now': 'Upgrade Plan Now',
      'monthly': '/ Month',
      'days_sub': '{days} Days Subscription',
      'current_plan': 'Current Plan',
      'subscribed_successfully': 'Successfully subscribed to the plan!',
      'insufficient_wallet_balance': 'Insufficient wallet balance. Please top up first.',

      // Auction Screen & Live Room
      'live_auctions': 'Live Auctions',
      'upcoming_auctions': 'Upcoming Auctions',
      'completed_auctions': 'Ended Auctions',
      'live_now': 'LIVE NOW',
      'starts_soon': 'Starts Soon',
      'current_highest_bid': 'Current Highest Bid',
      'minimum_step': 'Min. Increment',
      'you_are_top_bidder': 'You are currently the top bidder! Hold until timer ends',
      'outbid_warning': 'You have been outbid! Raise your offer to lead',
      'deposit_paid': 'Deposit: {amount} {currency}',
      'pay_deposit_to_bid': 'Pay Auction Deposit to Enter Live Bidding',
      'deposit_requirement_desc': 'A deposit of {amount} {currency} is required to participate in live auctions.',
      'pay_deposit_now': 'Confirm Deposit & Join Live Auction',
      'seller_dashboard': 'Seller Control Panel',
      'seller_cannot_bid': 'Bidding locked for seller',
      'accept_highest_bid_and_sell': 'Accept Top Bid & Award Auction',
      'bids_history': 'Recent Bids History',
      'custom_bid': 'Custom Bid Amount',
      'bid_success_message': 'Your bid of {amount} {currency} was placed successfully!',
      'spectator_role': 'Spectator',
      'active_bidder_role': 'Active Bidder',
      'seller_role': 'Seller',
      'bids_count': '{count} recorded bids',
      'auction_ended': 'Auction Ended',
      'time_left': 'Time Left',

      // Car Ads & Vehicles
      'all_vehicles': 'All Vehicles',
      'search_placeholder': 'Search car, make, or model...',
      'car_details': 'Car Details',
      'specifications': 'Specifications',
      'price': 'Price',
      'mileage': 'Mileage',
      'year': 'Year',
      'city': 'City',
      'condition': 'Condition',
      'transmission': 'Transmission',
      'fuel_type': 'Fuel Type',
      'contact_seller': 'Contact Seller',
      'call': 'Call',
      'chat': 'Chat',
      'add_to_favorites': 'Add to Favorites',
      'remove_from_favorites': 'Remove from Favorites',

      // Common / General
      'currency': 'LYD',
      'loading': 'Loading...',
      'error_occurred': 'An error occurred, please try again',
      'no_data_available': 'No data available right now',
      'network_error': 'Could not connect to server, check connection',
      'success': 'Success',
    },
  };

  /// Translate a key with optional dynamic variable replacement
  static String tr(String key, {String? langCode, Map<String, String>? params}) {
    final code = langCode ?? SettingsService.localeNotifier.value.languageCode;
    final dict = _localizedValues[code] ?? _localizedValues['ar']!;
    String translation = dict[key] ?? _localizedValues['ar']?[key] ?? key;

    if (params != null) {
      params.forEach((paramKey, paramValue) {
        translation = translation.replaceAll('{$paramKey}', paramValue);
      });
    }

    return translation;
  }
}

/// Handy extension on BuildContext for quick access to translations
extension TranslationExtension on BuildContext {
  String tr(String key, {Map<String, String>? params}) {
    final langCode = SettingsService.localeNotifier.value.languageCode;
    return AppTranslations.tr(key, langCode: langCode, params: params);
  }
}

