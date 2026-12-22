import 'package:flutter/material.dart';

import '../../../../core/session/account_type.dart';
import '../../../../shared/auth/auth_role_tabs.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_logo_widget.dart';
import '../../../widgets/auth_screen_background.dart';
import '../../../widgets/employer_form_layout.dart';

class EmployerAuthPage extends StatelessWidget {
  final VoidCallback onBack;
  final Widget child;

  const EmployerAuthPage({
    super.key,
    required this.onBack,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: AuthScreenBackground(
        showBottomWave: !keyboardOpen,
        compactBottomWave: true,
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: onBack,
              ),
            ),
            Expanded(
              child: EmployerFormScroll(
                centerWhenShort: !keyboardOpen,
                bottomPadding: keyboardOpen ? 20 : 58,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmployerAuthHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool showRoles;

  const EmployerAuthHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.showRoles = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 72, child: AppLogoSmall(width: 156)),
        const SizedBox(height: 12),
        if (showRoles) const AuthRoleTabs(selected: AccountType.employer),
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTextStyles.heading1,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondaryLight,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
