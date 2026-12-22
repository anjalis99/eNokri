import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';

/// Keeps forms readable on tablets and reachable in short, inset viewports.
class EmployerFormScroll extends StatelessWidget {
  final Widget child;
  final bool centerWhenShort;
  final double bottomPadding;

  const EmployerFormScroll({
    super.key,
    required this.child,
    this.centerWhenShort = false,
    this.bottomPadding = 20,
  });

  static const maxWidth = 520.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const topPadding = 16.0;
        final minHeight = centerWhenShort
            ? (constraints.maxHeight - topPadding - bottomPadding).clamp(
                0.0,
                double.infinity,
              )
            : 0.0;
        return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            AppSizes.homeGutter,
            topPadding,
            AppSizes.homeGutter,
            bottomPadding,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxWidth,
                minHeight: minHeight,
              ),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        );
      },
    );
  }
}

AppBar employerFormAppBar(
  BuildContext context,
  String title,
  Widget? leading, {
  Widget? trailing,
  bool centerTitle = true,
  Color backgroundColor = AppColors.screenBackground,
}) {
  final foreground = Theme.of(context).colorScheme.onSurface;
  final style = AppTextStyles.heading2.copyWith(color: foreground);
  final painter =
      TextPainter(
        text: TextSpan(text: title, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
      )..layout(
        maxWidth:
            (MediaQuery.sizeOf(context).width -
                    MediaQuery.paddingOf(context).horizontal -
                    112)
                .clamp(1.0, double.infinity),
      );
  final height = (painter.height + 16).clamp(kToolbarHeight, double.infinity);
  painter.dispose();
  return AppBar(
    toolbarHeight: height,
    backgroundColor: backgroundColor,
    foregroundColor: foreground,
    elevation: 0,
    scrolledUnderElevation: 0,
    surfaceTintColor: Colors.transparent,
    title: Text(
      title,
      style: style,
      softWrap: true,
      overflow: TextOverflow.clip,
      textAlign: centerTitle ? TextAlign.center : TextAlign.start,
    ),
    centerTitle: centerTitle,
    leading: leading,
    titleSpacing: centerTitle ? 0 : AppSizes.homeGutter,
    actions: [
      ?trailing,
      if (trailing == null && centerTitle) const SizedBox(width: 56),
    ],
  );
}

/// Inside Scaffold.body so the keyboard resizes the form and save action together.
class EmployerFormWithSave extends StatelessWidget {
  final Widget child;
  final Widget action;

  const EmployerFormWithSave({
    super.key,
    required this.child,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    final footer = DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.cardLight,
        border: Border(top: BorderSide(color: AppColors.borderLight)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.homeGutter,
          vertical: 8,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: EmployerFormScroll.maxWidth,
            ),
            child: action,
          ),
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: child),
            if (constraints.maxHeight < 145)
              Flexible(
                child: SingleChildScrollView(primary: false, child: footer),
              )
            else
              footer,
          ],
        ),
      ),
    );
  }
}

void showEmployerPhotoSourceSheet(
  BuildContext context, {
  required String cameraLabel,
  required String galleryLabel,
  required VoidCallback onCamera,
  required VoidCallback onGallery,
}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSizes.sheetRadius),
      ),
    ),
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.camera_alt_outlined,
                color: AppColors.secondary,
              ),
              title: Text(cameraLabel, style: AppTextStyles.bodyMedium),
              onTap: onCamera,
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.secondary,
              ),
              title: Text(galleryLabel, style: AppTextStyles.bodyMedium),
              onTap: onGallery,
            ),
          ],
        ),
      ),
    ),
  );
}
