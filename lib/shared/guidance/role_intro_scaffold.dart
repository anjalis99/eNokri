import 'package:flutter/material.dart';

import '../../app/themes/app_colors.dart';
import '../../app/widgets/app_button.dart';
import 'benefit_point_tile.dart';
import 'how_it_works_step_row.dart';

class RoleIntroScaffold extends StatelessWidget {
  final String heading;
  final String description;
  final List<BenefitPointData> benefits;
  final String howItWorksTitle;
  final List<HowItWorksStep> steps;
  final String primaryCtaLabel;
  final VoidCallback onPrimaryCta;
  final String secondaryCtaLabel;
  final VoidCallback onSecondaryCta;
  final Color accent;
  final Widget? headerImage;
  final Widget Function(String label, VoidCallback onPressed)?
  primaryButtonBuilder;

  const RoleIntroScaffold({
    super.key,
    required this.heading,
    required this.description,
    required this.benefits,
    required this.howItWorksTitle,
    required this.steps,
    required this.primaryCtaLabel,
    required this.onPrimaryCta,
    required this.secondaryCtaLabel,
    required this.onSecondaryCta,
    this.accent = AppColors.orange,
    this.headerImage,
    this.primaryButtonBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final hPad = 24.0;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 16),
                children: [
                  if (headerImage != null) ...[
                    headerImage!,
                    const SizedBox(height: 16),
                  ],
                  Text(
                    heading,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    description,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textGray,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  ...benefits.map(
                    (b) => BenefitPointTile(
                      icon: b.icon,
                      title: b.title,
                      description: b.description,
                      accent: accent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  HowItWorksStepRow(
                    sectionTitle: howItWorksTitle,
                    steps: steps,
                    accent: accent,
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 12 + padding.bottom),
              child: Column(
                children: [
                  primaryButtonBuilder?.call(primaryCtaLabel, onPrimaryCta) ??
                      AppButton(
                        text: primaryCtaLabel,
                        backgroundColor: accent,
                        onPressed: onPrimaryCta,
                      ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: onSecondaryCta,
                    child: Text(
                      secondaryCtaLabel,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BenefitPointData {
  final IconData icon;
  final String title;
  final String description;

  const BenefitPointData({
    required this.icon,
    required this.title,
    required this.description,
  });
}
