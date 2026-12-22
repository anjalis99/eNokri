import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';

/// Auth / splash background — gradient + responsive bottom brand wave.
///
/// The asset [backgroundAsset] is a full-screen splash art (≈780×1688).
/// On login/OTP we only show the bottom decorative band so forms stay clear.
/// On splash we cover the full screen with [BoxFit.cover].
///
/// Bottom brand colors (orange left / navy right) always paint under the system
/// nav / home-indicator inset so no white gap appears below the art.
class AuthScreenBackground extends StatefulWidget {
  final Widget child;
  final bool safeTop;
  final bool safeBottom;
  final bool showBottomWave;
  final bool compactBottomWave;
  final bool useGradient;
  final double backgroundOpacity;
  final bool showBackgroundImage;

  /// When true (splash), paint the full splash art edge-to-edge.
  final bool fullBleedBackground;

  const AuthScreenBackground({
    super.key,
    required this.child,
    this.safeTop = true,
    this.safeBottom = true,
    this.showBottomWave = false,
    this.compactBottomWave = false,
    this.useGradient = true,
    this.backgroundOpacity = 0.18,
    this.showBackgroundImage = false,
    this.fullBleedBackground = false,
  });

  static const String backgroundAsset = 'assets/icons/splashbackground.png';

  /// Brand colors sampled from splash art bottom edge.
  static const Color brandOrange = Color(0xFFF75307);
  static const Color brandNavy = Color(0xFF0A214C);

  /// Bottom wave band height — scales with screen, clamped for small/tall phones.
  static double waveHeightFor(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    // ~20% of screen, but keep readable on short / tall devices
    return (h * 0.20).clamp(110.0, 200.0) + bottomInset;
  }

  static const SystemUiOverlayStyle overlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  );

  @override
  State<AuthScreenBackground> createState() => _AuthScreenBackgroundState();
}

class _AuthScreenBackgroundState extends State<AuthScreenBackground> {
  @override
  void deactivate() {
    FocusManager.instance.primaryFocus?.unfocus();
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final waveH = widget.compactBottomWave
        ? 48 + bottomInset
        : AuthScreenBackground.waveHeightFor(context);
    final showBrandBottom = widget.fullBleedBackground || widget.showBottomWave;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AuthScreenBackground.overlayStyle,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.hardEdge,
        children: [
          // Base fill
          Positioned.fill(
            child: widget.useGradient
                ? const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppColors.authBackgroundGradient,
                    ),
                  )
                : const ColoredBox(color: AppColors.screenBackground),
          ),

          // Behind art / system nav: orange left, navy right (no white gap)
          if (showBrandBottom)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: widget.fullBleedBackground
                  ? (bottomInset + 48).clamp(48.0, 120.0)
                  : waveH,
              child: const IgnorePointer(
                child: CustomPaint(
                  painter: _BrandWavePainter(),
                  child: SizedBox.expand(),
                ),
              ),
            ),

          // Splash: full-bleed cover (no gaps on any aspect ratio)
          if (widget.fullBleedBackground)
            Positioned.fill(
              child: IgnorePointer(
                child: Image.asset(
                  AuthScreenBackground.backgroundAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  width: size.width,
                  height: size.height,
                  filterQuality: FilterQuality.medium,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),

          // Auth screens: only bottom orange/navy wave band
          if (!widget.fullBleedBackground && widget.showBottomWave)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: waveH,
              child: IgnorePointer(child: _BottomWaveBand(height: waveH)),
            )
          else if (!widget.fullBleedBackground &&
              widget.showBackgroundImage &&
              widget.backgroundOpacity > 0)
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: widget.backgroundOpacity.clamp(0.0, 0.35),
                  child: Image.asset(
                    AuthScreenBackground.backgroundAsset,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                    filterQuality: FilterQuality.low,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),

          // Keep the form mounted when the keyboard hides the wave layers.
          Positioned.fill(
            key: const ValueKey('auth-content'),
            child: SafeArea(
              top: widget.safeTop,
              bottom: widget.safeBottom,
              maintainBottomViewPadding: true,
              child: GestureDetector(
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                behavior: HitTestBehavior.deferToChild,
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clips the splash art to a bottom band so left/right curves always fill width.
class _BottomWaveBand extends StatelessWidget {
  final double height;

  const _BottomWaveBand({required this.height});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Diagonal brand fill so transparent PNG edges never show white
          const CustomPaint(
            painter: _BrandWavePainter(),
            child: SizedBox.expand(),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: width,
              height: height,
              child: Image.asset(
                AuthScreenBackground.backgroundAsset,
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
                width: width,
                height: height,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => const CustomPaint(
                  painter: _BrandWavePainter(),
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full wave-band underlay: orange (left) → navy (right), matching splash art.
class _BrandWavePainter extends CustomPainter {
  const _BrandWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final navy = Paint()..color = AuthScreenBackground.brandNavy;
    final orange = Paint()..color = AuthScreenBackground.brandOrange;

    canvas.drawRect(Offset.zero & size, navy);

    // Diagonal matches splash art: more orange mid-band, ~8% orange at bottom edge.
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.72, 0)
      ..lineTo(size.width * 0.08, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, orange);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Form surface for Employer authentication and profile setup.
class AuthFormCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const AuthFormCard({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}

/// India flag + +91 prefix for mobile fields.
class IndiaMobilePrefix extends StatelessWidget {
  const IndiaMobilePrefix({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ExcludeSemantics(
            child: Text('🇮🇳', style: TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 6),
          Text(
            '+91',
            style: AppTextStyles.inputText.copyWith(
              color: AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 22, color: AppColors.borderLight),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
