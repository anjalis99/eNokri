import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Reusable CTA button — Container/InkWell based (avoids M3 ElevatedButton
/// grey-surface bugs on some OEM devices).
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;
  final bool fitLabel;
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
    this.fitLabel = false,
    this.width,
    this.height = 52,
    this.prefixIcon,
    this.backgroundColor,
    this.textColor,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveWidth = width ?? double.infinity;
    final bg = backgroundColor ?? AppColors.primary;
    final fg = textColor ?? Colors.white;
    final enabled = onPressed != null && !isLoading;
    final radius = BorderRadius.circular(borderRadius.r);
    // Use .r (not .h) so button height stays stable across devices.
    final btnHeight = height.r.clamp(44.0, 60.0);

    if (isOutlined) {
      return SizedBox(
        width: effectiveWidth,
        height: btnHeight,
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: bg, width: 1.5),
          ),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: radius,
            child: Center(child: _buildChild(bg)),
          ),
        ),
      );
    }

    return SizedBox(
      width: effectiveWidth,
      height: btnHeight,
      child: Material(
        color: enabled ? bg : bg.withValues(alpha: 0.55),
        borderRadius: radius,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: radius,
          child: Center(child: _buildChild(fg)),
        ),
      ),
    );
  }

  Widget _buildChild(Color color) {
    if (isLoading) {
      return SizedBox(
        width: 22.r,
        height: 22.r,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(
            isOutlined ? AppColors.primary : Colors.white,
          ),
        ),
      );
    }
    if (prefixIcon != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(prefixIcon, size: 20.sp, color: color),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.button.copyWith(color: color),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }
    if (fitLabel) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: AppTextStyles.button.copyWith(color: color),
          ),
        ),
      );
    }
    return Text(
      label,
      style: AppTextStyles.button.copyWith(color: color),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
    );
  }
}
