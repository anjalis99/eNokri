import 'package:flutter/material.dart';

/// Shared chrome sizes for Home app bar + bottom navigation.
/// Keep both aligned to Material standard toolbar height (56).
class AppChromeSizes {
  AppChromeSizes._();

  /// Standard Material toolbar / app-bar content height.
  static const double appBarHeight = kToolbarHeight; // 56

  /// Bottom nav white card body height (same family as app bar).
  static const double bottomNavBarBody = 56;

  /// Active tab circle diameter.
  static const double bottomNavCircle = 48;

  /// Space above the bar so the circle can float.
  static const double bottomNavFloatRoom = 20;

  static const double bottomNavNotchGap = 5;
  static const double bottomNavTopRadius = 16;

  static const double bottomNavActiveIcon = 24;
  static const double bottomNavInactiveIcon = 22;
  static const double bottomNavLabelSize = 10;

  /// Avatar / action button inside home app bar.
  static const double appBarAvatar = 40;
  static const double appBarAction = 40;
  static const double appBarIcon = 22;

  static double bottomNavTotalHeight(BuildContext context) {
    final labelHeight = MediaQuery.textScalerOf(context)
        .scale(bottomNavLabelSize) * 1.2;
    final contentHeight = 52 + 2 * labelHeight;
    return contentHeight.clamp(bottomNavFloatRoom + bottomNavBarBody,
            double.infinity) +
        MediaQuery.paddingOf(context).bottom;
  }

  static double contentBottomInset(BuildContext context) {
    return bottomNavTotalHeight(context);
  }

  /// Bottom gap for scroll content above the floating nav.
  /// Bar body + float room + extra 10 so About / Logout clear the nav on all devices.
  /// No system inset — nav already covers it.
  static const double scrollBottomGap =
      bottomNavBarBody + bottomNavFloatRoom + 12 + 10; // 98
}
