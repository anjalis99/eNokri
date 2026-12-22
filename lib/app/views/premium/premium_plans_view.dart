import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/premium_controller.dart';
import '../../data/premium_models.dart';
import '../../routes/app_pages.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../utils/premium_format.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/skeleton_box.dart';

class PremiumPlansView extends StatefulWidget {
  const PremiumPlansView({super.key});

  @override
  State<PremiumPlansView> createState() => _PremiumPlansViewState();
}

class _PremiumPlansViewState extends State<PremiumPlansView> {
  final PremiumController controller = Get.find<PremiumController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.loadPlans(silent: controller.plansData.value != null);
    });
  }

  Future<void> _onBuy(PremiumPlan plan) async {
    if (controller.isBuying.value) return;
    final confirmed = await Get.bottomSheet<bool>(
      _ConfirmPurchaseSheet(plan: plan),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
    if (confirmed == true) controller.startPurchase(plan);
  }

  Future<void> _openPlanDetails(PremiumPlan plan, {required bool hideBuy}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PlanDetailSheet(
        plan: plan,
        hideBuy: hideBuy,
        isBuying: controller.isBuying.value,
        onBuy: () {
          Navigator.of(context).pop();
          _onBuy(plan);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.screenBackground,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.chevron_left,
              color: AppColors.textDark,
              size: 28,
            ),
            onPressed: AppUtils.safeBack,
          ),
          title: Text(
            'premium_plans_title'.tr,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          centerTitle: true,
        ),
        body: Obx(() {
          final data = controller.plansData.value;
          if (controller.isLoading.value && data == null) {
            return const _PlansSkeleton();
          }
          if (data == null &&
              controller.error.value.isNotEmpty &&
              !controller.isUnavailable.value) {
            return _ErrorState(
              message: controller.error.value,
              onRetry: controller.loadPlans,
            );
          }

          final unavailable = controller.isUnavailable.value;
          final plans = controller.plans;
          return RefreshIndicator(
            onRefresh: () => controller.loadPlans(silent: data != null),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                if (unavailable) ...[
                  const _ComingSoonBanner(),
                  const SizedBox(height: 16),
                ],
                if (data != null) ...[
                  _StatusHeader(current: controller.current),
                  const SizedBox(height: 20),
                ],
                if (plans.isEmpty && !unavailable)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: EmptyStateView(
                      icon: Icons.workspace_premium_outlined,
                      accent: AppColors.premiumGold,
                      title: 'premium_no_plans_title'.tr,
                      message: 'premium_no_plans_message'.tr,
                    ),
                  ),
                ...plans.map(
                  (plan) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _PlanCard(
                      plan: plan,
                      hideBuy: unavailable,
                      isBuying: controller.isBuying.value,
                      onBuy: () => _onBuy(plan),
                      onOpenDetails: () =>
                          _openPlanDetails(plan, hideBuy: unavailable),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: () => Get.toNamed(Routes.paymentHistory),
                    icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: Text('premium_history_link'.tr),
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

class _StatusHeader extends StatelessWidget {
  final PremiumStatus? current;

  const _StatusHeader({required this.current});

  @override
  Widget build(BuildContext context) {
    final status = current;
    final active = status != null && (status.hasActivePlan || status.isPremium);
    final planName = status?.plan?.name ?? '';
    final days = status?.daysRemaining;
    final expiresAt = status?.expiresAt;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: active
              ? const [Color(0xFF3A2A00), Color(0xFF8A6100)]
              : const [AppColors.primary, Color(0xFF1A3F82)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(40),
              shape: BoxShape.circle,
            ),
            child: Icon(
              active ? Icons.workspace_premium : Icons.person_outline,
              color: active ? const Color(0xFFFFD66B) : Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  active ? 'premium_current_plan_label'.tr : 'premium_basic_account'.tr,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withAlpha(200),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  active && planName.isNotEmpty
                      ? planName
                      : (active ? 'premium_member'.tr : 'premium_basic_subtitle'.tr),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                if (active && (days != null || expiresAt != null)) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      if (days != null)
                        _HeaderPill(
                          text: 'premium_days_left'
                              .trParams({'days': days.toString()}),
                        ),
                      if (expiresAt != null)
                        _HeaderPill(
                          text: 'premium_valid_till'.trParams(
                            {'date': PremiumFormat.date(expiresAt)},
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final String text;

  const _HeaderPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(36),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final PremiumPlan plan;
  final bool hideBuy;
  final bool isBuying;
  final VoidCallback onBuy;
  final VoidCallback onOpenDetails;

  const _PlanCard({
    required this.plan,
    required this.hideBuy,
    required this.isBuying,
    required this.onBuy,
    required this.onOpenDetails,
  });

  @override
  Widget build(BuildContext context) {
    final highlight = plan.isCurrent;
    final benefits = plan.displayBenefits;
    final preview = benefits.take(5).toList();
    final remaining = benefits.length - preview.length;
    const activeBg = Color(0xFFF1F8F3);

    return Material(
      color: highlight ? activeBg : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onOpenDetails,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: highlight ? activeBg : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: highlight ? AppColors.success : AppColors.border,
              width: highlight ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(10),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      plan.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  if (plan.isCurrent)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'premium_active_plan'.tr,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    plan.formattedPrice,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  if (plan.durationLabel.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '/ ${plan.durationLabel}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textGray,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              _PlanBenefitsPanel(
                benefits: preview,
                moreCount: remaining,
                descriptionFallback: plan.description,
                onOpenDetails: onOpenDetails,
              ),
              const SizedBox(height: 12),
              _buildAction(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAction() {
    if (plan.isFree) {
      return Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bolt, size: 16, color: AppColors.textGray),
            const SizedBox(width: 4),
            Text(
              'premium_applied_automatically'.tr,
              style: const TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: AppColors.textGray,
              ),
            ),
          ],
        ),
      );
    }
    if (plan.isCurrent) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 180, maxWidth: 280),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.success.withAlpha(64)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_rounded,
                    size: 16, color: AppColors.success),
                const SizedBox(width: 6),
                Text(
                  'premium_active_plan'.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    // Coming soon OR API canPurchase=false → hide disabled Buy.
    if (hideBuy || !plan.canPurchase) return const SizedBox.shrink();

    final label = 'premium_buy_price'.trParams({'price': plan.formattedPrice});
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 180, maxWidth: 280),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isBuying ? null : onBuy,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFE0E0E0),
              disabledForegroundColor: AppColors.textGray,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: isBuying
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.shopping_bag_outlined, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _PlanBenefitsPanel extends StatelessWidget {
  final List<String> benefits;
  final int moreCount;
  final String descriptionFallback;
  final VoidCallback onOpenDetails;

  const _PlanBenefitsPanel({
    required this.benefits,
    required this.moreCount,
    required this.descriptionFallback,
    required this.onOpenDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F8F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.success.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.success.withAlpha(28),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  size: 16,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'premium_plan_benefits_for_you'.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (benefits.isNotEmpty) ...[
            ...benefits.map(
              (b) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        b,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textDark,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (moreCount > 0)
              Padding(
                padding: const EdgeInsets.only(left: 26, bottom: 4),
                child: Text(
                  'premium_more_benefits'
                      .trParams({'count': moreCount.toString()}),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ] else if (descriptionFallback.isNotEmpty) ...[
            Text(
              descriptionFallback,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textGray,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
          ] else ...[
            Text(
              'premium_no_benefits_listed'.tr,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textGray,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 4),
          ],
          TextButton(
            onPressed: onOpenDetails,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'premium_view_plan_details'.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.arrow_forward_rounded, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanDetailSheet extends StatelessWidget {
  final PremiumPlan plan;
  final bool hideBuy;
  final bool isBuying;
  final VoidCallback onBuy;

  const _PlanDetailSheet({
    required this.plan,
    required this.hideBuy,
    required this.isBuying,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    final benefits = plan.displayBenefits;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFDDDDDD),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: plan.isFree
                                ? [
                                    AppColors.premiumGold.withAlpha(40),
                                    AppColors.premiumGold.withAlpha(12),
                                  ]
                                : [
                                    AppColors.primary.withAlpha(46),
                                    AppColors.primary.withAlpha(12),
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          plan.isFree
                              ? Icons.card_giftcard_rounded
                              : Icons.workspace_premium_rounded,
                          color: plan.isFree
                              ? AppColors.premiumGold
                              : AppColors.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'premium_plan_details'.tr,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textGray,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              plan.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            if (plan.isCurrent) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.success,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'premium_active_plan'.tr,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                            if (plan.durationLabel.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withAlpha(18),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${'premium_plan_duration'.tr}: ${plan.durationLabel}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF8E8), Color(0xFFFFEFC2)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      plan.formattedPrice,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  if (plan.description.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      plan.description,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textGray,
                        height: 1.45,
                      ),
                    ),
                  ],
                  if (benefits.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'premium_whats_included'.tr,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...benefits.map(
                      (b) => Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7FAF8),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.success.withAlpha(46),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                b,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textDark,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 16),
                    Text(
                      'premium_plan_benefits'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 12 + bottom),
            child: _buildSheetAction(),
          ),
        ],
      ),
    );
  }

  Widget _buildSheetAction() {
    if (plan.isFree) {
      return Row(
        children: [
          const Icon(Icons.bolt, size: 16, color: AppColors.textGray),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              'premium_applied_automatically'.tr,
              style: const TextStyle(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: AppColors.textGray,
              ),
            ),
          ),
        ],
      );
    }
    if (plan.isCurrent) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5E9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.success.withAlpha(64)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_rounded,
                size: 16, color: AppColors.success),
            const SizedBox(width: 6),
            Text(
              'premium_active_plan'.tr,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.success,
              ),
            ),
          ],
        ),
      );
    }
    if (hideBuy || !plan.canPurchase) {
      return const SizedBox.shrink();
    }

    final label = 'premium_buy_price'.trParams({'price': plan.formattedPrice});
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 200, maxWidth: 320),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isBuying ? null : onBuy,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFE0E0E0),
              disabledForegroundColor: AppColors.textGray,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: isBuying
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.shopping_bag_outlined, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _ComingSoonBanner extends StatelessWidget {
  const _ComingSoonBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.premiumGoldBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.premiumGold.withAlpha(120)),
      ),
      child: Row(
        children: [
          const Icon(Icons.hourglass_top_rounded, color: AppColors.premiumGold),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'premium_coming_soon'.tr,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.premiumGoldDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmPurchaseSheet extends StatelessWidget {
  final PremiumPlan plan;

  const _ConfirmPurchaseSheet({required this.plan});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFDDDDDD),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(
                Icons.workspace_premium,
                color: AppColors.premiumGold,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'premium_confirm_title'.tr,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F6F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _row('premium_confirm_plan'.tr, plan.name),
                if (plan.durationLabel.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _row('premium_confirm_duration'.tr, plan.durationLabel),
                ],
                const SizedBox(height: 8),
                _row('premium_confirm_amount'.tr, plan.formattedPrice,
                    bold: true),
              ],
            ),
          ),
          if (plan.displayBenefits.isNotEmpty) ...[
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'premium_plan_benefits_for_you'.tr,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ),
            const SizedBox(height: 8),
            ...plan.displayBenefits.take(4).map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            b,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textDark,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
          const SizedBox(height: 10),
          Text(
            'premium_confirm_note'.tr,
            style: const TextStyle(fontSize: 12, color: AppColors.textGray),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Get.back(result: false),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFDDDDDD)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'cancel'.tr,
                    style: const TextStyle(color: AppColors.textLabel),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Get.back(result: true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'premium_confirm_pay'
                        .trParams({'price': plan.formattedPrice}),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textGray),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: bold ? 16 : 14,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlansSkeleton extends StatelessWidget {
  const _PlansSkeleton();

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const SkeletonBox(height: 96, radius: 16),
          const SizedBox(height: 20),
          for (var i = 0; i < 3; i++) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 140, height: 16),
                  SizedBox(height: 12),
                  SkeletonBox(width: 100, height: 24),
                  SizedBox(height: 14),
                  SkeletonBox(height: 12),
                  SizedBox(height: 8),
                  SkeletonBox(width: 220, height: 12),
                  SizedBox(height: 16),
                  SkeletonBox(height: 44, radius: 10),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRetry,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.15),
          EmptyStateView(
            icon: Icons.error_outline,
            accent: AppColors.danger,
            message: message,
            buttonLabel: 'retry'.tr,
            onButtonPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
