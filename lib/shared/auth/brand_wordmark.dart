import 'package:flutter/material.dart';

import '../../app/constants/app_assets.dart';

/// Hero wordmark for welcome / account selection — full uncropped logo.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key});

  /// Wordmark frame after content-crop + padding.
  static const double aspectRatio = 1.77;

  @override
  Widget build(BuildContext context) {
    final width =
        (MediaQuery.sizeOf(context).width * 0.78).clamp(250.0, 340.0);

    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Image.asset(
          AppAssets.logo,
          fit: BoxFit.contain,
          alignment: Alignment.center,
          filterQuality: FilterQuality.high,
          gaplessPlayback: true,
          isAntiAlias: true,
        ),
      ),
    );
  }
}
