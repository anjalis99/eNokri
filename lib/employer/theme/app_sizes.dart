import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Shared layout sizes for home chrome (app bar + bottom nav).
class AppSizes {
  AppSizes._();

  static const double buttonHeight = 54;
  static const double buttonRadius = 15;
  static const double fieldRadius = 12;
  static const double statusRadius = 20;
  static const double dialogRadius = 16;
  static const double sheetRadius = 20;
  static const double cardRadius = 14;
  static const double homeContentWidth = 840;
  static const double homeGutter = 16;
  static const double homeSectionGap = 20;
  static const double homeToolbarHeight = 56;
  static const double touchTarget = 48;

  /// Material-standard toolbar / app-bar height.
  static double get appBarHeight => 56.r;

  /// Bottom navigation bar content height (excludes system safe area).
  static double get bottomNavHeight => 56.r;

  /// Icon size inside app bar / bottom nav items.
  static double get navIconSize => 24.r;

  /// Center create-job FAB on bottom nav.
  static double get createJobButton => 48.r;
}
