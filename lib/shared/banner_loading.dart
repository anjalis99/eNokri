import 'package:flutter/material.dart';

import 'promo_banner_layout.dart';

/// Banner slot shown while the banner API or image is still loading.
class BannerLoadingCard extends StatelessWidget {
  final double height;
  final Color background;
  final Color indicatorColor;

  const BannerLoadingCard({
    super.key,
    required this.height,
    this.background = const Color(0xFFF0F4FA),
    this.indicatorColor = const Color(0xFFFF6B2C),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(PromoBannerLayout.borderRadius),
      ),
      child: SizedBox(
        width: 28,
        height: 28,
        child: CircularProgressIndicator(
          strokeWidth: 2.6,
          color: indicatorColor,
        ),
      ),
    );
  }
}
