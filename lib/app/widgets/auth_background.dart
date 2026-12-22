import 'package:flutter/material.dart';
import '../constants/app_assets.dart';
import '../themes/app_colors.dart';

/// Shared background scaffold for auth and onboarding screens.
class AuthBackground extends StatelessWidget {
  final Widget child;
  final bool showSplashArt;
  final bool useSafeArea;

  const AuthBackground({
    super.key,
    required this.child,
    this.showSplashArt = false,
    this.useSafeArea = true,
  });

  static const Color _splashNavy = Color(0xFF1A2747);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      extendBody: showSplashArt,
      extendBodyBehindAppBar: showSplashArt,
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            if (showSplashArt) ...[
              // Fallback so bottom corners never show white on any device.
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 220,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 58,
                      child: ColoredBox(color: AppColors.orange),
                    ),
                    Expanded(
                      flex: 42,
                      child: ColoredBox(color: _splashNavy),
                    ),
                  ],
                ),
              ),
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final h = constraints.maxHeight;
                    return OverflowBox(
                      alignment: Alignment.bottomCenter,
                      minWidth: w,
                      maxWidth: w * 1.06,
                      minHeight: h,
                      maxHeight: h * 1.08,
                      child: Image.asset(
                        AppAssets.splashBackground,
                        width: w * 1.06,
                        height: h * 1.08,
                        fit: BoxFit.cover,
                        alignment: Alignment.bottomCenter,
                        filterQuality: FilterQuality.high,
                        gaplessPlayback: true,
                      ),
                    );
                  },
                ),
              ),
            ],
            useSafeArea ? SafeArea(child: child) : child,
          ],
        ),
      ),
    );
  }
}
