import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../localization/translation_keys.dart';
import '../theme/app_colors.dart';

/// Shared scroll helpers for employer (job provider) screens.
///
/// Android feels janky / "shaky" with [BouncingScrollPhysics], especially
/// when paired with [RefreshIndicator] and heavy list rebuilds. Prefer
/// clamping physics everywhere on provider side.
class EmployerScroll {
  EmployerScroll._();

  /// Vertical lists / CustomScrollView (works with RefreshIndicator).
  static const ScrollPhysics physics = AlwaysScrollableScrollPhysics(
    parent: ClampingScrollPhysics(),
  );

  /// Horizontal chips / carousels.
  static const ScrollPhysics horizontalPhysics = ClampingScrollPhysics();

  /// Trigger pagination only on real user scroll updates (not metrics
  /// changes from list growth after a previous loadMore).
  static bool shouldLoadMore(
    ScrollNotification notification, {
    double threshold = 280,
  }) {
    if (notification is! ScrollUpdateNotification) return false;
    if (notification.metrics.axis != Axis.vertical) return false;
    return notification.metrics.extentAfter <= threshold;
  }
}

/// Removes glow/stretch overscroll that feels like "kampan" on OEM skins
/// (MIUI / HyperOS / Poco) while keeping RefreshIndicator-friendly physics.
class EmployerScrollBehavior extends ScrollBehavior {
  const EmployerScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => EmployerScroll.physics;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class EmployerLoadMoreButton extends StatelessWidget {
  final VoidCallback onPressed;
  const EmployerLoadMoreButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: TextButton(
          onPressed: onPressed,
          child: Text(
            TKeys.loadMore.tr,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
