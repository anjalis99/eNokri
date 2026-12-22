import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../constants/app_assets.dart';
import '../../controllers/splash_controller.dart';
import '../../themes/app_colors.dart';

class SplashView extends GetView<SplashController> {
  const SplashView({super.key});

  /// Matches splash art bottom-right navy.
  static const Color _splashNavy = Color(0xFF1A2747);

  static Size _logoBox(Size size) {
    final w = math.min(size.width * 0.82, 360.0).clamp(220.0, 360.0);
    return Size(w, w / 1.77);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final logoBox = _logoBox(size);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        body: SizedBox(
          width: size.width,
          height: size.height,
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 220,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 58, child: ColoredBox(color: AppColors.orange)),
                    Expanded(flex: 42, child: ColoredBox(color: _splashNavy)),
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
              // Full wordmark centered — no rounded plate (plate was clipping edges).
              Center(
                child: SizedBox(
                  width: logoBox.width,
                  height: logoBox.height,
                  child: Image.asset(
                    AppAssets.logo,
                    fit: BoxFit.contain,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.high,
                    gaplessPlayback: true,
                    isAntiAlias: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
