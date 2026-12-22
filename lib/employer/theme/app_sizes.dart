import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Shared layout sizes for home chrome (app bar + bottom nav).
class AppSizes {
  AppSizes._();

  /// Material-standard toolbar / app-bar height.
  static double get appBarHeight => 56.r;

  /// Bottom navigation bar content height (excludes system safe area).
  static double get bottomNavHeight => 56.r;

  /// Icon size inside app bar / bottom nav items.
  static double get navIconSize => 24.r;

  /// Center create-job FAB on bottom nav.
  static double get createJobButton => 48.r;
}
