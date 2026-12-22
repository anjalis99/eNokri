import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../models/subscription_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_navigator.dart';
import '../../utils/helpers.dart';
import '../../localization/translation_keys.dart';
import 'subscription_controller.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  static Future<void> _showPlanDetails(
    BuildContext context, {
    required SubscriptionPlan plan,
    required bool isDark,
    required bool isCurrentPlan,
    required bool isBuying,
    required VoidCallback onBuy,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PlanDetailSheet(
        plan: plan,
        isDark: isDark,
        isCurrentPlan: isCurrentPlan,
        isBuying: isBuying,
        onBuy: onBuy,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<SubscriptionController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20.sp,
            color:
                isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
          onPressed: () => AppNavigator.back(),
        ),
        title: Text(
          TKeys.subscriptionPlans.tr,
          style: AppTextStyles.heading4.copyWith(
            color:
                isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        centerTitle: false,
      ),
      body: Obx(() {
        if (ctrl.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }
        if (ctrl.isError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.wifi_off_rounded,
                  size: 48.sp,
                  color: AppColors.textSecondaryLight,
                ),
                SizedBox(height: 12.h),
                Text(ctrl.errorMessage, style: AppTextStyles.bodyMedium),
                SizedBox(height: 16.h),
                ElevatedButton.icon(
                  onPressed: ctrl.loadData,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(TKeys.retry.tr),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        // Read reactive values here so outer Obx tracks them
        final plans = ctrl.plans.toList();
        final currentSubPlanId = ctrl.currentSub.value?.plan?.id;
        final isBuying = ctrl.isBuying.value;

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: ctrl.loadData,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 8.h),
                    // ── Current Plan Banner ──────────────
                    _CurrentPlanBanner(isDark: isDark),
                    SizedBox(height: 20.h),
                    // ── Section Header ───────────────────
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Text(
                        TKeys.chooseAPlan.tr,
                        style: AppTextStyles.heading3.copyWith(
                          color:
                              isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimaryLight,
                        ),
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Text(
                        TKeys.unlockPremiumFeatures.tr,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                    ),
                    SizedBox(height: 12.h),
                  ],
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final plan = plans[index];
                    return Padding(
                      padding: EdgeInsets.only(bottom: 14.h),
                      child: _PlanCard(
                        plan: plan,
                        isDark: isDark,
                        currentSubPlanId: currentSubPlanId,
                        isBuying: isBuying,
                        onBuy: () => ctrl.initiatePurchase(plan),
                        onOpenDetails: () => _showPlanDetails(
                          context,
                          plan: plan,
                          isDark: isDark,
                          isCurrentPlan: currentSubPlanId == plan.id,
                          isBuying: isBuying,
                          onBuy: () {
                            Get.back();
                            ctrl.initiatePurchase(plan);
                          },
                        ),
                      ),
                    );
                  }, childCount: plans.length),
                ),
              ),
              SliverToBoxAdapter(child: SizedBox(height: 24.h)),
            ],
          ),
        );
      }),
    );
  }
}

// ── Current Plan Banner ─────────────────────────────────────────────────────

class _CurrentPlanBanner extends StatelessWidget {
  final bool isDark;
  const _CurrentPlanBanner({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<SubscriptionController>();
    return Obx(() {
      final current = ctrl.currentSub.value;
      if (current == null || !current.hasActivePlan) {
        return _NoPlanBanner(isDark: isDark);
      }
      final sub = current.subscription;
      final plan = current.plan;
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFD6418), Color(0xFFEA580C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.30),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Decorative circle
              Positioned(
                right: -20,
                top: -20,
                child: Container(
                  width: 100.r,
                  height: 100.r,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                right: 30,
                bottom: -30,
                child: Container(
                  width: 80.r,
                  height: 80.r,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            TKeys.activePlan.tr,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      plan?.name ?? TKeys.subscriptionFallback.tr,
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      current.message,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      children: [
                        _InfoChip(
                          icon: Icons.calendar_today_rounded,
                          label: TKeys.expiresOn.trParams({
                            'date': Helpers.formatDateString(
                              current.expiresAt ?? sub?.endDate,
                            ),
                          }),
                        ),
                        SizedBox(width: 8.w),
                        _InfoChip(
                          icon: Icons.hourglass_bottom_rounded,
                          label: TKeys.daysLeft.trParams({
                            'count': '${sub?.daysRemaining ?? 0}',
                          }),
                        ),
                      ],
                    ),
                    // if (plan != null) ...[
                    //   SizedBox(height: 12.h),
                    //   _PlanFeaturesRow(plan: plan, onWhite: true),
                    // ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _NoPlanBanner extends StatelessWidget {
  final bool isDark;
  const _NoPlanBanner({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : const Color(0xFFFFF7F2),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.subscriptions_outlined,
                color: AppColors.primary,
                size: 22.sp,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    TKeys.noActivePlan.tr,
                    style: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    TKeys.subscribeToPostJobs.tr,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondaryLight,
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

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.sp, color: Colors.white),
          SizedBox(width: 4.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.sp,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Plan Card ────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isDark;
  final int? currentSubPlanId;
  final bool isBuying;
  final VoidCallback onBuy;
  final VoidCallback onOpenDetails;

  const _PlanCard({
    required this.plan,
    required this.isDark,
    required this.currentSubPlanId,
    required this.isBuying,
    required this.onBuy,
    required this.onOpenDetails,
  });

  bool get isCurrentPlan => currentSubPlanId == plan.id;

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? AppColors.cardDark : AppColors.cardLight;
    final borderColor =
        isCurrentPlan
            ? AppColors.activeStatus
            : (isDark ? AppColors.borderDark : AppColors.borderLight);
    final benefits = plan.displayBenefits;
    final preview = benefits.take(5).toList();
    final remaining = benefits.length - preview.length;

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        onTap: onOpenDetails,
        borderRadius: BorderRadius.circular(16.r),
        child: Ink(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: borderColor, width: isCurrentPlan ? 2 : 1),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF000000).withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                decoration: BoxDecoration(
                  color:
                      isCurrentPlan
                          ? AppColors.activeStatusBg
                          : plan.isFree
                          ? AppColors.secondary.withValues(alpha: 0.07)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.03)
                              : const Color(0xFFFAFAFA)),
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(15.r)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40.r,
                      height: 40.r,
                      decoration: BoxDecoration(
                        color:
                            isCurrentPlan
                                ? AppColors.activeStatus.withValues(alpha: 0.12)
                                : plan.isFree
                                ? AppColors.secondary.withValues(alpha: 0.12)
                                : AppColors.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isCurrentPlan
                            ? Icons.check_circle_rounded
                            : plan.isFree
                            ? Icons.card_giftcard_rounded
                            : Icons.workspace_premium_rounded,
                        color: isCurrentPlan
                            ? AppColors.activeStatus
                            : plan.isFree
                            ? AppColors.secondary
                            : AppColors.primary,
                        size: 20.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  plan.name,
                                  style: AppTextStyles.heading4.copyWith(
                                    color: isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimaryLight,
                                  ),
                                ),
                              ),
                              if (isCurrentPlan) ...[
                                SizedBox(width: 6.w),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.w,
                                    vertical: 2.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.activeStatus,
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                  child: Text(
                                    TKeys.activePlan.tr,
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            plan.durationLabel,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          plan.formattedPrice,
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w800,
                            color: plan.isFree
                                ? AppColors.secondary
                                : AppColors.primary,
                          ),
                        ),
                        if (!plan.isFree)
                          Text(
                            '+ GST',
                            style: TextStyle(
                              fontSize: 10.sp,
                              color: AppColors.textHintLight,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
                child: _PlanBenefitsPanel(
                  benefits: preview,
                  moreCount: remaining,
                  isDark: isDark,
                  descriptionFallback: plan.description,
                  onOpenDetails: onOpenDetails,
                ),
              ),
              SizedBox(height: 12.h),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                child: _PlanCTA(
                  plan: plan,
                  isCurrentPlan: isCurrentPlan,
                  isBuying: isBuying,
                  onBuy: onBuy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanBenefitsPanel extends StatelessWidget {
  final List<String> benefits;
  final int moreCount;
  final bool isDark;
  final String descriptionFallback;
  final VoidCallback onOpenDetails;

  const _PlanBenefitsPanel({
    required this.benefits,
    required this.moreCount,
    required this.isDark,
    required this.descriptionFallback,
    required this.onOpenDetails,
  });

  @override
  Widget build(BuildContext context) {
    final panelBg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : const Color(0xFFF3F8F5);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 8.h),
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28.r,
                height: 28.r,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  Icons.verified_rounded,
                  size: 16.sp,
                  color: AppColors.success,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  TKeys.planBenefitsForYou.tr,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          if (benefits.isNotEmpty) ...[
            ...benefits.map(
              (benefit) => Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 16.sp,
                      color: AppColors.success,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        benefit,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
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
                padding: EdgeInsets.only(left: 24.w, bottom: 2.h),
                child: Text(
                  TKeys.moreBenefits.trParams({'count': '$moreCount'}),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ] else if (descriptionFallback.isNotEmpty) ...[
            Text(
              descriptionFallback,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondaryLight,
                height: 1.4,
              ),
            ),
            SizedBox(height: 4.h),
          ] else ...[
            Text(
              TKeys.noBenefitsListed.tr,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondaryLight,
                height: 1.35,
              ),
            ),
            SizedBox(height: 4.h),
          ],
          TextButton(
            onPressed: onOpenDetails,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.secondary,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  TKeys.viewPlanDetails.tr,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: 2.w),
                Icon(Icons.arrow_forward_rounded, size: 16.sp),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanDetailSheet extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isDark;
  final bool isCurrentPlan;
  final bool isBuying;
  final VoidCallback onBuy;

  const _PlanDetailSheet({
    required this.plan,
    required this.isDark,
    required this.isCurrentPlan,
    required this.isBuying,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    final benefits = plan.displayBenefits;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final sheetBg = isDark ? AppColors.surfaceDark : Colors.white;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: 10.h),
          Container(
            width: 40.w,
            height: 4.h,
            decoration: BoxDecoration(
              color: AppColors.borderLight,
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 12.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52.r,
                        height: 52.r,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: plan.isFree
                                ? [
                                    AppColors.secondary.withValues(alpha: 0.15),
                                    AppColors.secondary.withValues(alpha: 0.05),
                                  ]
                                : [
                                    AppColors.primary.withValues(alpha: 0.18),
                                    AppColors.primary.withValues(alpha: 0.05),
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        child: Icon(
                          plan.isFree
                              ? Icons.card_giftcard_rounded
                              : Icons.workspace_premium_rounded,
                          color: plan.isFree
                              ? AppColors.secondary
                              : AppColors.primary,
                          size: 26.sp,
                        ),
                      ),
                      SizedBox(width: 14.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              TKeys.planDetails.tr,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondaryLight,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              plan.name,
                              style: AppTextStyles.heading3.copyWith(
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight,
                              ),
                            ),
                            if (plan.durationLabel.isNotEmpty) ...[
                              SizedBox(height: 6.h),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 4.h,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.secondary
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20.r),
                                ),
                                child: Text(
                                  '${TKeys.planDuration.tr}: ${plan.durationLabel}',
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 18.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF4EC), Color(0xFFFFE8D6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Row(
                      children: [
                        Text(
                          plan.formattedPrice,
                          style: TextStyle(
                            fontSize: 28.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        if (!plan.isFree) ...[
                          SizedBox(width: 8.w),
                          Text(
                            '+ GST',
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: AppColors.textSecondaryLight,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (plan.description.isNotEmpty) ...[
                    SizedBox(height: 16.h),
                    Text(
                      plan.description,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                        height: 1.45,
                      ),
                    ),
                  ],
                  SizedBox(height: 18.h),
                  _PlanFeaturesRow(plan: plan, onWhite: false),
                  if (benefits.isNotEmpty) ...[
                    SizedBox(height: 20.h),
                    Text(
                      TKeys.whatsIncluded.tr,
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    ...benefits.map(
                      (b) => Container(
                        width: double.infinity,
                        margin: EdgeInsets.only(bottom: 8.h),
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.04)
                              : const Color(0xFFF7FAF8),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 18.sp,
                              color: AppColors.success,
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: Text(
                                b,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 12.h + bottom),
            child: _PlanCTA(
              plan: plan,
              isCurrentPlan: isCurrentPlan,
              isBuying: isBuying,
              onBuy: onBuy,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanFeaturesRow extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool onWhite;
  const _PlanFeaturesRow({required this.plan, required this.onWhite});

  @override
  Widget build(BuildContext context) {
    final features = plan.features;
    return Row(
      children: [
        _FeatureItem(
          icon: Icons.work_outline_rounded,
          label: '${features.jobPosts}',
          subLabel: TKeys.jobPostsLabel.tr,
          onWhite: onWhite,
        ),
        _FeatureDivider(onWhite: onWhite),
        _FeatureItem(
          icon: Icons.star_border_rounded,
          label: '${features.featuredJobs}',
          subLabel: TKeys.featuredJobsLabel.tr,
          onWhite: onWhite,
        ),
        _FeatureDivider(onWhite: onWhite),
        _FeatureItem(
          icon: Icons.description_outlined,
          label: '${features.resumeViews}',
          subLabel: TKeys.resumeViewsLabel.tr,
          onWhite: onWhite,
        ),
      ],
    );
  }
}

class _FeatureDivider extends StatelessWidget {
  final bool onWhite;
  const _FeatureDivider({required this.onWhite});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 32.h,
      color:
          onWhite
              ? Colors.white.withValues(alpha: 0.25)
              : AppColors.borderLight,
    );
  }
}

class _FeatureItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subLabel;
  final bool onWhite;
  const _FeatureItem({
    required this.icon,
    required this.label,
    required this.subLabel,
    required this.onWhite,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = onWhite ? Colors.white : AppColors.textPrimaryLight;
    final subColor =
        onWhite
            ? Colors.white.withValues(alpha: 0.75)
            : AppColors.textSecondaryLight;
    return Expanded(
      child: Column(
        children: [
          Icon(
            icon,
            size: 18.sp,
            color: onWhite ? Colors.white : AppColors.primary,
          ),
          SizedBox(height: 3.h),
          Text(
            label,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          Text(subLabel, style: TextStyle(fontSize: 10.sp, color: subColor)),
        ],
      ),
    );
  }
}

// ── Plan CTA ─────────────────────────────────────────────────────────────────

class _PlanCTA extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isCurrentPlan;
  final bool isBuying;
  final VoidCallback onBuy;

  const _PlanCTA({
    required this.plan,
    required this.isCurrentPlan,
    required this.isBuying,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    if (plan.isFree) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: AppColors.secondary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Text(
          TKeys.appliedAutomatically.tr,
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.secondary,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }
    if (isCurrentPlan) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: AppColors.activeStatusBg,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: AppColors.activeStatus.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 16.sp,
              color: AppColors.activeStatus,
            ),
            SizedBox(width: 6.w),
            Text(
              TKeys.activePlan.tr,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.activeStatus,
              ),
            ),
          ],
        ),
      );
    }
    // API canPurchase=false → disabled Buy was shown; hide it completely.
    if (!plan.canPurchase) {
      return const SizedBox.shrink();
    }
    // Purchasable plan — centered for a cleaner card layout.
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: 180.w, maxWidth: 280.w),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isBuying ? null : onBuy,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor:
                  AppColors.primary.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
              padding: EdgeInsets.symmetric(vertical: 13.h, horizontal: 18.w),
              elevation: 0,
            ),
            child: isBuying
                ? SizedBox(
                    height: 18.r,
                    width: 18.r,
                    child: const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.shopping_bag_outlined, size: 18.sp),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          '${TKeys.buyNow.tr}  ${plan.formattedPrice}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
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
