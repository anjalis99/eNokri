import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../constants/app_assets.dart';

/// Brand logo with context-aware sizing (transparent PNG, no white box).
class AppLogo extends StatelessWidget {
  final bool centered;
  final double height;
  final double? width;

  /// Auth screens: large brand logo, same size/position everywhere.
  final bool responsiveAuth;

  /// Wordmark frame after content-crop + padding (width / height).
  static const double logoAspect = 1.77;

  const AppLogo({
    super.key,
    this.centered = false,
    this.height = 64,
    this.width,
    this.responsiveAuth = false,
  });

  /// Wide transparent wordmark — sized by width; height from aspect ratio.
  static Size authLogoSize(BuildContext context) {
    final sw = MediaQuery.sizeOf(context).width;
    final sh = MediaQuery.sizeOf(context).height;
    final logoW = ((sw - 40) * 0.82).clamp(240.0, 340.0);
    final logoH = math.min(logoW / logoAspect, (sh * 0.20).clamp(120.0, 180.0));
    return Size(logoW, logoH);
  }

  static double authTopGap(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    return (h * 0.03).clamp(12.0, 28.0);
  }

  static double authAfterLogoGap(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    return (h * 0.018).clamp(10.0, 20.0);
  }

  @override
  Widget build(BuildContext context) {
    late final double resolvedHeight;
    late final double logoWidth;

    if (responsiveAuth) {
      final s = authLogoSize(context);
      resolvedHeight = s.height;
      logoWidth = s.width;
    } else {
      resolvedHeight = height;
      logoWidth = width ?? (resolvedHeight * logoAspect);
    }

    final image = Image.asset(
      AppAssets.logo,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      isAntiAlias: true,
    );

    final boxed = SizedBox(
      height: resolvedHeight,
      width: logoWidth,
      child: image,
    );

    return centered
        ? Center(child: boxed)
        : Align(alignment: Alignment.centerLeft, child: boxed);
  }
}

/// Shared auth logo block — identical size & gaps on every auth screen.
class AuthLogoHeader extends StatelessWidget {
  const AuthLogoHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(height: AppLogo.authTopGap(context)),
        const AppLogo(
          centered: true,
          responsiveAuth: true,
        ),
        SizedBox(height: AppLogo.authAfterLogoGap(context)),
      ],
    );
  }
}
