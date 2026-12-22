import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../localization/translation_keys.dart';
import '../../models/subscription_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/helpers.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/common_button.dart';
import '../../widgets/common_loader.dart';
import '../../widgets/employer_form_layout.dart';
import '../../widgets/employer_page_content.dart';
import '../../widgets/empty_state_widget.dart';
import 'subscription_controller.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  Future<void> _showPlanDetails(
    BuildContext context,
    SubscriptionController controller,
    SubscriptionPlan plan,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.sheetRadius),
        ),
      ),
      builder: (_) => _PlanDetailSheet(
        plan: plan,
        action: Obx(
          () => _PlanAction(
            plan: plan,
            isCurrent: controller.currentSub.value?.plan?.id == plan.id,
            isBuying: controller.isBuying.value,
            onBuy: () {
              Get.back();
              controller.initiatePurchase(plan);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SubscriptionController>();
    return Scaffold(
      appBar: employerFormAppBar(
        context,
        TKeys.subscriptionPlans.tr,
        const AppBackButton(),
      ),
      body: EmployerPageContent(
        child: Obx(() {
          if (controller.isLoading) return const AppLoader();
          if (controller.isError) {
            return AppErrorWidget(
              message: controller.errorMessage,
              onRetry: controller.loadData,
            );
          }
          final plans = controller.plans.toList();
          final current = controller.currentSub.value;
          final isBuying = controller.isBuying.value;
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: controller.loadData,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _CurrentPlanBanner(current: current),
                        const SizedBox(height: 24),
                        Semantics(
                          header: true,
                          child: Text(
                            TKeys.chooseAPlan.tr,
                            style: AppTextStyles.heading3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          TKeys.unlockPremiumFeatures.tr,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (plans.isEmpty)
                  SliverToBoxAdapter(
                    child: EmptyStateWidget(
                      icon: Icons.subscriptions_outlined,
                      message: TKeys.noSubscriptionPlans.tr,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverList.separated(
                      itemCount: plans.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (_, index) {
                        final plan = plans[index];
                        return _PlanCard(
                          plan: plan,
                          isCurrent: current?.plan?.id == plan.id,
                          isBuying: isBuying,
                          onOpenDetails: () =>
                              _showPlanDetails(context, controller, plan),
                          onBuy: () => controller.initiatePurchase(plan),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _CurrentPlanBanner extends StatelessWidget {
  const _CurrentPlanBanner({required this.current});

  final CurrentSubscriptionData? current;

  @override
  Widget build(BuildContext context) {
    final active = current;
    if (active == null || !active.hasActivePlan) {
      return EmployerPanel(
        color: AppColors.aboutPeach,
        borderColor: AppColors.primary.withValues(alpha: 0.25),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _PlanIcon(
              icon: Icons.subscriptions_outlined,
              color: AppColors.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(TKeys.noActivePlan.tr, style: AppTextStyles.labelLarge),
                  Text(
                    TKeys.subscribeToPostJobs.tr,
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return EmployerPanel(
      borderColor: AppColors.activeStatus.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PlanLabel(label: TKeys.activePlan.tr, color: AppColors.success),
          const SizedBox(height: 10),
          Text(
            active.plan?.name ?? TKeys.subscriptionFallback.tr,
            style: AppTextStyles.heading3,
          ),
          if (active.message.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              active.message,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondaryLight,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PlanLabel(
                icon: Icons.event_outlined,
                color: AppColors.secondary,
                label: TKeys.expiresOn.trParams({
                  'date': Helpers.formatDateString(
                    active.expiresAt ?? active.subscription?.endDate,
                  ),
                }),
              ),
              _PlanLabel(
                icon: Icons.hourglass_bottom_rounded,
                color: AppColors.secondary,
                label: TKeys.daysLeft.trParams({
                  'count': '${active.subscription?.daysRemaining ?? 0}',
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.isCurrent,
    required this.isBuying,
    required this.onOpenDetails,
    required this.onBuy,
  });

  final SubscriptionPlan plan;
  final bool isCurrent;
  final bool isBuying;
  final VoidCallback onOpenDetails;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final benefits = plan.displayBenefits;
    final preview = benefits.take(5);
    final more = benefits.length - preview.length;
    return EmployerPanel(
      borderColor: isCurrent
          ? AppColors.activeStatus.withValues(alpha: 0.40)
          : null,
      onTap: onOpenDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PlanHeading(plan: plan),
          const SizedBox(height: 12),
          _PlanPrice(plan: plan),
          const Divider(height: 28, color: AppColors.borderLight),
          Semantics(
            header: true,
            child: Text(
              TKeys.planBenefitsForYou.tr,
              style: AppTextStyles.labelLarge,
            ),
          ),
          const SizedBox(height: 8),
          if (benefits.isEmpty)
            Text(
              plan.description.isEmpty
                  ? TKeys.noBenefitsListed.tr
                  : plan.description,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondaryLight,
              ),
              maxLines: plan.description.isEmpty ? null : 3,
              overflow: TextOverflow.ellipsis,
            )
          else ...[
            for (final benefit in preview) _Benefit(label: benefit),
            if (more > 0)
              Text(
                TKeys.moreBenefits.trParams({'count': '$more'}),
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.secondary,
                ),
              ),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: onOpenDetails,
              style: TextButton.styleFrom(foregroundColor: AppColors.secondary),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text(TKeys.viewPlanDetails.tr)),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
          ),
          _PlanAction(
            plan: plan,
            isCurrent: isCurrent,
            isBuying: isBuying,
            onBuy: onBuy,
          ),
        ],
      ),
    );
  }
}

class _PlanHeading extends StatelessWidget {
  const _PlanHeading({required this.plan});

  final SubscriptionPlan plan;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PlanIcon(
          icon: plan.isFree
              ? Icons.card_giftcard_rounded
              : Icons.workspace_premium_outlined,
          color: plan.isFree ? AppColors.secondary : AppColors.primary,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            spacing: 4,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(plan.name, style: AppTextStyles.heading4),
              ),
              if (plan.durationLabel.isNotEmpty)
                Text(
                  plan.durationLabel,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondaryLight,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanIcon extends StatelessWidget {
  const _PlanIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
    ),
    child: Icon(icon, color: color, size: 22),
  );
}

class _PlanPrice extends StatelessWidget {
  const _PlanPrice({required this.plan});

  final SubscriptionPlan plan;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 2,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        plan.formattedPrice,
        style: AppTextStyles.heading2.copyWith(
          color: plan.isFree ? AppColors.secondary : AppColors.primary,
        ),
      ),
      if (!plan.isFree)
        Text(
          '+ GST',
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textSecondaryLight,
          ),
        ),
    ],
  );
}

class _PlanLabel extends StatelessWidget {
  const _PlanLabel({required this.label, required this.color, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(AppSizes.statusRadius),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            style: AppTextStyles.labelMedium.copyWith(color: color),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );
}

class _PlanAction extends StatelessWidget {
  const _PlanAction({
    required this.plan,
    required this.isCurrent,
    required this.isBuying,
    required this.onBuy,
  });

  final SubscriptionPlan plan;
  final bool isCurrent;
  final bool isBuying;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    if (plan.isFree || isCurrent) {
      return Center(
        child: _PlanLabel(
          label: plan.isFree
              ? TKeys.appliedAutomatically.tr
              : TKeys.activePlan.tr,
          icon: plan.isFree ? null : Icons.check_circle_outline_rounded,
          color: plan.isFree ? AppColors.secondary : AppColors.success,
        ),
      );
    }
    if (!plan.canPurchase) return const SizedBox.shrink();
    return AppButton(
      label: '${TKeys.buyNow.tr}  ${plan.formattedPrice}',
      prefixIcon: Icons.shopping_bag_outlined,
      backgroundColor: AppColors.primaryDark,
      isLoading: isBuying,
      onPressed: onBuy,
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.check_circle_outline_rounded,
          size: 18,
          color: AppColors.success,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
      ],
    ),
  );
}

class _PlanDetailSheet extends StatelessWidget {
  const _PlanDetailSheet({required this.plan, required this.action});

  final SubscriptionPlan plan;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final benefits = plan.displayBenefits;
    final features = plan.features;
    return LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.88),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: [
                    Text(
                      TKeys.planDetails.tr,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _PlanHeading(plan: plan),
                    const SizedBox(height: 12),
                    EmployerPanel(
                      color: AppColors.aboutPeach,
                      child: _PlanPrice(plan: plan),
                    ),
                    if (plan.description.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(plan.description, style: AppTextStyles.bodyMedium),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _PlanLabel(
                          icon: Icons.work_outline_rounded,
                          color: AppColors.secondary,
                          label:
                              '${features.jobPosts} ${TKeys.jobPostsLabel.tr}',
                        ),
                        _PlanLabel(
                          icon: Icons.star_border_rounded,
                          color: AppColors.secondary,
                          label:
                              '${features.featuredJobs} ${TKeys.featuredJobsLabel.tr}',
                        ),
                        _PlanLabel(
                          icon: Icons.description_outlined,
                          color: AppColors.secondary,
                          label:
                              '${features.resumeViews} ${TKeys.resumeViewsLabel.tr}',
                        ),
                      ],
                    ),
                    if (benefits.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Semantics(
                        header: true,
                        child: Text(
                          TKeys.whatsIncluded.tr,
                          style: AppTextStyles.labelLarge,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final benefit in benefits) _Benefit(label: benefit),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: action,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
