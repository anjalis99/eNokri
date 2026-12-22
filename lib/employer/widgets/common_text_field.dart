import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';

class AppTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? prefixText;
  final int? maxLines;
  final int? maxLength;
  final bool enabled;
  final bool readOnly;
  final VoidCallback? onTap;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final bool showCounter;
  final BoxConstraints? prefixIconConstraints;

  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.prefixText,
    this.maxLines = 1,
    this.maxLength,
    this.enabled = true,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.focusNode,
    this.showCounter = false,
    this.prefixIconConstraints,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.inputLabel.copyWith(
            color: theme.brightness == Brightness.light
                ? AppColors.textPrimaryLight
                : AppColors.textSecondaryDark,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          errorBuilder: (context, message) => Text(
            message,
            style: AppTextStyles.inputError.copyWith(color: AppColors.error),
          ),
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          obscureText: obscureText,
          maxLines: maxLines,
          maxLength: maxLength,
          enabled: enabled,
          readOnly: readOnly,
          onTap: onTap,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          inputFormatters: inputFormatters,
          focusNode: focusNode,
          style: AppTextStyles.inputText.copyWith(
            color: theme.brightness == Brightness.light
                ? AppColors.textPrimaryLight
                : AppColors.textPrimaryDark,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.inputHint.copyWith(
              color: AppColors.textHintLight,
            ),
            prefixText: prefixText,
            prefixStyle: AppTextStyles.inputText.copyWith(
              color: theme.brightness == Brightness.light
                  ? AppColors.textPrimaryLight
                  : AppColors.textPrimaryDark,
            ),
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            prefixIconConstraints: prefixIconConstraints,
            counterText: showCounter ? null : '',
            contentPadding: const EdgeInsets.all(16),
            border: _fieldBorder(),
            enabledBorder: _fieldBorder(),
            // Keep disabled fields visually aligned with enabled ones.
            disabledBorder: _fieldBorder(),
            focusedBorder: _fieldBorder(color: AppColors.secondary, width: 1.5),
            errorBorder: _fieldBorder(color: AppColors.error),
            focusedErrorBorder: _fieldBorder(
              color: AppColors.error,
              width: 1.5,
            ),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
      ],
    );
  }

  static OutlineInputBorder _fieldBorder({
    Color color = AppColors.borderLight,
    double width = 1,
  }) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
