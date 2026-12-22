import 'package:flutter/material.dart';
import '../../widgets/app_logo_widget.dart';
import '../../widgets/auth_screen_background.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      extendBody: true,
      body: AuthScreenBackground(
        safeTop: true,
        safeBottom: false,
        showBottomWave: false,
        fullBleedBackground: true,
        useGradient: false,
        backgroundOpacity: 1,
        child: Center(
          child: Padding(
            // Keep logo clear of bottom brand curves on all aspect ratios.
            padding: EdgeInsets.only(bottom: size.height * 0.06),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (size.width * 0.7).clamp(0.0, 260.0),
              ),
              child: const AppLogoWidget(width: 260, showTagline: true),
            ),
          ),
        ),
      ),
    );
  }
}
