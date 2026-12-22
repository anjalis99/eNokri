import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../themes/app_chrome_sizes.dart';

/// Fixed white navigation bar with a peach selected tab.
/// Tabs: Home | Search | Request | My Jobs | Account
class CurvedBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<int> badgeCounts;

  const CurvedBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.badgeCounts = const [0, 0, 0, 0, 0],
  });

  static const int tabCount = 5;

  static const Color _activeColor = Color(0xFFC2500F);

  // Standard sizes (shared with home app bar via AppChromeSizes)
  static const double circleSize = AppChromeSizes.bottomNavCircle;
  static const double notchGap = AppChromeSizes.bottomNavNotchGap;
  static const double barBody = AppChromeSizes.bottomNavBarBody;
  static const double floatRoom = AppChromeSizes.bottomNavFloatRoom;
  static const double topRadius = AppChromeSizes.bottomNavTopRadius;
  static const Duration animDuration = Duration(milliseconds: 280);

  static double contentBottomInset(BuildContext context) {
    return AppChromeSizes.contentBottomInset(context);
  }

  static double totalHeight(BuildContext context) {
    return AppChromeSizes.bottomNavTotalHeight(context);
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeColor;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final selected = currentIndex.clamp(0, tabCount - 1);
    return Container(
      height: totalHeight(context),
      padding: EdgeInsets.only(top: 4, bottom: bottomPad),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x16000000),
            blurRadius: 20, offset: Offset(0, -5))],
      ),
      child: Row(
        children: List.generate(tabCount, (i) {
          final isSelected = i == selected;
          return Expanded(
            child: Semantics(
              button: true,
              selected: isSelected,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTap(i);
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: 44,
                        width: 48,
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            if (isSelected)
                              Container(
                                width: 48, height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFDEEE4),
                                  borderRadius: BorderRadius.circular(22),
                                ),
                              ),
                            Icon(
                              _iconFor(i),
                              color: isSelected ? active : const Color(0xFF666666),
                              size: 24,
                            ),
                            if (_badgeFor(i) > 0)
                              Positioned(
                                right: -5, top: -5,
                                child: _NavCountBadge(count: _badgeFor(i)),
                              ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Text(
                            _labelFor(i).tr,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isSelected ? active : const Color(0xFF666666),
                              fontSize: AppChromeSizes.bottomNavLabelSize,
                              height: 1.2,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  static IconData _iconFor(int i) {
    switch (i) {
      case 0:
        return Icons.home_outlined;
      case 1:
        return Icons.search_rounded;
      case 2:
        return Icons.add_circle_outline_rounded;
      case 3:
        return Icons.calendar_month_outlined;
      case 4:
        return Icons.person_outline;
      default:
        return Icons.home_outlined;
    }
  }

  static String _labelFor(int i) {
    switch (i) {
      case 0:
        return 'nav_home';
      case 1:
        return 'nav_search';
      case 2:
        return 'nav_job_request';
      case 3:
        return 'nav_my_jobs';
      case 4:
        return 'nav_account';
      default:
        return 'nav_home';
    }
  }

  int _badgeFor(int index) {
    if (index < 0 || index >= badgeCounts.length) return 0;
    return badgeCounts[index];
  }
}

class _NavCountBadge extends StatelessWidget {
  final int count;

  const _NavCountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : '$count';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      decoration: BoxDecoration(
        color: const Color(0xFFE53935),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}

