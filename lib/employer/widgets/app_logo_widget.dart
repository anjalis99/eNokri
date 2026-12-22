import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/constants/app_assets.dart';

/// Full transparent wordmark for employer auth / marketing screens.
class AppLogoWidget extends StatelessWidget {
  final double width;
  // kept for API compatibility; tagline is embedded in the image
  final bool showTagline;

  static const double logoAspect = 1.77;

  const AppLogoWidget({super.key, this.width = 240, this.showTagline = false});

  @override
  Widget build(BuildContext context) {
    final w = width.w.clamp(0.0, width);
    return SizedBox(
      width: w,
      child: AspectRatio(
        aspectRatio: logoAspect,
        child: Image.asset(
          AppAssets.logo,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          gaplessPlayback: true,
          isAntiAlias: true,
        ),
      ),
    );
  }
}

/// Header logo — slightly smaller, still the full wordmark (not a stretched square).
class AppLogoSmall extends StatelessWidget {
  final double width;
  final double? height;
  final bool centered;
  final AlignmentGeometry alignment;

  static const double logoAspect = 1.77;

  const AppLogoSmall({
    super.key,
    this.width = 170,
    this.height,
    this.centered = true,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final w = width.w.clamp(0.0, width);
    final logo = SizedBox(
      width: w,
      height: height?.h ?? (w / logoAspect),
      child: Image.asset(
        AppAssets.logo,
        fit: BoxFit.contain,
        alignment: alignment,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        isAntiAlias: true,
      ),
    );
    if (!centered) return logo;
    return Center(child: logo);
  }
}
