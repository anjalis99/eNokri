import '../../app/constants/app_assets.dart';

class AssetConstants {
  AssetConstants._();

  static const String _images = 'assets/images';
  static const String _icons = 'assets/icons';
  static const String _lottie = 'assets/lottie';

  // Images
  static const String appLogo = AppAssets.logo;
  static const String splashLogo = AppAssets.logo;
  static const String placeholder = '$_images/placeholder.png';
  static const String avatarPlaceholder = '$_images/avatar_placeholder.png';
  static const String companyPlaceholder = '$_images/company_placeholder.png';
  static const String emptyJobs = '$_images/empty_jobs.png';
  static const String emptyCandidates = '$_images/empty_candidates.png';
  static const String emptyNotifications = '$_images/empty_notifications.png';
  static const String noInternet = '$_images/no_internet.png';
  static const String verifiedBadge = '$_images/verified_badge.png';

  // Lottie
  static const String lottieLoading = '$_lottie/loading.json';
  static const String lottieSuccess = '$_lottie/success.json';
  static const String lottieEmpty = '$_lottie/empty.json';
  static const String lottieError = '$_lottie/error.json';
  static const String lottieNoInternet = '$_lottie/no_internet.json';
}
