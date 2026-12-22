/// Shared banner sizing for Job Seeker and Employer home carousels.
///
/// Height always follows the available width and the banner's real aspect
/// ratio, so admin artwork stays fully visible on phones and tablets.
class PromoBannerLayout {
  PromoBannerLayout._();

  /// Job seeker admin crop target is 1200×600.
  static const double fallbackAspect = 2.0;

  /// Employer admin crop target is 1200×840.
  static const double employerAspect = 1200 / 840;
  static const double horizontalPadding = 16;
  static const double borderRadius = 16;

  static double safeAspect(double aspect) {
    if (!aspect.isFinite || aspect <= 0) return fallbackAspect;
    return aspect;
  }

  /// Card height for a banner that must stay fully visible at [width].
  static double heightForWidth(double width, double aspect) {
    if (!width.isFinite || width <= 0) return 0;
    return width / safeAspect(aspect);
  }

  /// Uses the tallest banner so every slide can show in full with [BoxFit.contain].
  static double aspectForUncropped(
    Iterable<double> aspects, {
    double fallback = fallbackAspect,
  }) {
    double? tallest;
    for (final aspect in aspects) {
      if (!aspect.isFinite || aspect <= 0) continue;
      if (tallest == null || aspect < tallest) tallest = aspect;
    }
    return tallest ?? fallback;
  }
}
