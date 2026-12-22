import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controllers/premium_controller.dart';
import '../../data/premium_models.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../utils/premium_format.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/skeleton_box.dart';

class PaymentHistoryView extends StatefulWidget {
  const PaymentHistoryView({super.key});

  @override
  State<PaymentHistoryView> createState() => _PaymentHistoryViewState();
}

class _PaymentHistoryViewState extends State<PaymentHistoryView> {
  final PremiumController controller = Get.find<PremiumController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadHistory());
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
            'premium_history_title'.tr,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          centerTitle: true,
        ),
        body: Obx(() {
          final items = controller.history;
          if (controller.isHistoryLoading.value && items.isEmpty) {
            return const _HistorySkeleton();
          }

          Widget content;
          if (controller.historyError.value.isNotEmpty && items.isEmpty) {
            content = EmptyStateView(
              icon: Icons.error_outline,
              accent: AppColors.danger,
              message: controller.historyError.value,
              buttonLabel: 'retry'.tr,
              onButtonPressed: controller.loadHistory,
            );
          } else if (controller.isUnavailable.value && items.isEmpty) {
            content = EmptyStateView(
              icon: Icons.hourglass_top_rounded,
              accent: AppColors.premiumGold,
              message: 'premium_coming_soon'.tr,
            );
          } else if (items.isEmpty) {
            content = EmptyStateView(
              icon: Icons.receipt_long_outlined,
              title: 'premium_history_empty_title'.tr,
              message: 'premium_history_empty_message'.tr,
            );
          } else {
            return RefreshIndicator(
              onRefresh: controller.loadHistory,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _TransactionCard(item: items[i]),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: controller.loadHistory,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.12),
                content,
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final PremiumTransaction item;

  const _TransactionCard({required this.item});

  void _copyId() {
    Clipboard.setData(ClipboardData(text: item.transactionId));
    AppUtils.showSuccess('premium_txn_copied'.tr);
  }

  @override
  Widget build(BuildContext context) {
    final paidAt = PremiumFormat.dateTime(item.paidAt ?? item.createdAt);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.planName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              _StatusChip(status: item.paymentStatus),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            PremiumFormat.amount(item.amount, item.currency),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          if (paidAt.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              paidAt,
              style: const TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          ],
          if (item.transactionId.isNotEmpty) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: _copyId,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F6F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Text(
                      'premium_txn_id'.tr,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.transactionId,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.copy_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg, String key) = switch (status) {
      'completed' => (
          const Color(0xFF2E7D32),
          const Color(0xFFE8F5E9),
          'premium_status_completed'
        ),
      'pending' => (
          const Color(0xFFB26A00),
          const Color(0xFFFFF3E0),
          'premium_status_pending'
        ),
      'failed' => (
          const Color(0xFFC62828),
          const Color(0xFFFFEBEE),
          'premium_status_failed'
        ),
      _ => (AppColors.textGray, AppColors.greyLight, ''),
    };
    final label = key.isEmpty ? status : key.tr;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _HistorySkeleton extends StatelessWidget {
  const _HistorySkeleton();

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, __) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 150, height: 14),
              SizedBox(height: 10),
              SkeletonBox(width: 90, height: 18),
              SizedBox(height: 8),
              SkeletonBox(width: 120, height: 10),
              SizedBox(height: 12),
              SkeletonBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
