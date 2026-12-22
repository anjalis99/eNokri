import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';
import 'common_loader.dart';

/// Employer call to action with a minimum height and a wrapping label.
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;
  final double? width;
  final double height;
  final IconData? prefixIcon;
  final Color? backgroundColor;
  final Color? textColor;
  final double borderRadius;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
    this.width,
    this.height = AppSizes.buttonHeight,
    this.prefixIcon,
    this.backgroundColor,
    this.textColor,
    this.borderRadius = AppSizes.buttonRadius,
  });

  @override
  Widget build(BuildContext context) {
    final background = backgroundColor ?? AppColors.primary;
    final foreground = isOutlined ? background : textColor ?? Colors.white;
    final enabled = onPressed != null && !isLoading;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      side: isOutlined
          ? BorderSide(color: background, width: 1.5)
          : BorderSide.none,
    );
    final labelWidget = Text(
      label,
      style: AppTextStyles.button.copyWith(color: foreground),
      textAlign: TextAlign.center,
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: isLoading ? label : null,
      child: SizedBox(
        width: width ?? double.infinity,
        child: Material(
          color: isOutlined
              ? Colors.transparent
              : enabled
              ? background
              : background.withValues(alpha: 0.55),
          shape: shape,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            customBorder: shape,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: height.clamp(48.0, double.infinity),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Center(
                  heightFactor: 1,
                  child: isLoading
                      ? AppLoader(size: 22, color: foreground)
                      : prefixIcon == null
                      ? labelWidget
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(prefixIcon, size: 20, color: foreground),
                            const SizedBox(width: 8),
                            Flexible(child: labelWidget),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
