import 'package:flutter/material.dart';

/// Shared scroll helpers for job-seeker lists.
///
/// Clamping physics + no stretch/glow keeps lists from feeling shaky
/// ("kampan") while RefreshIndicator and pagination rebuild the list.
class SeekerScroll {
  SeekerScroll._();

  static const ScrollPhysics physics = AlwaysScrollableScrollPhysics(
    parent: ClampingScrollPhysics(),
  );

  static const ScrollPhysics horizontalPhysics = ClampingScrollPhysics();

  /// Load more only on a real user scroll, not on metrics changes from
  /// list growth after a previous page is appended.
  static bool shouldLoadMore(
    ScrollNotification notification, {
    double threshold = 280,
  }) {
    if (notification is! ScrollUpdateNotification) return false;
    if (notification.metrics.axis != Axis.vertical) return false;
    return notification.metrics.extentAfter <= threshold;
  }
}

class SeekerScrollBehavior extends MaterialScrollBehavior {
  const SeekerScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => SeekerScroll.physics;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
