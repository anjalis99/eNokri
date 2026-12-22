import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/session/account_type.dart';
import '../../../shared/clear_notifications_action.dart';
import '../../../shared/job_activity_notice.dart';
import '../../localization/translation_keys.dart';
import '../../models/notification_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/common_dialog.dart';
import '../../widgets/employer_form_layout.dart';
import '../../widgets/employer_page_content.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/shimmer_loader.dart';
import 'notifications_controller.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final controller = Get.find<NotificationsController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.openAndMarkAllRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: employerFormAppBar(
        context,
        TKeys.notifications.tr,
        const AppBackButton(),
        trailing: ClearNotificationsAction(
          clearing: controller.clearing,
          sessionKey: () => controller.clearSession,
          onClear: controller.clearAll,
          confirmationBuilder: (_) => AppCommonDialog(
            title: 'notifications_clear_title'.tr,
            message: 'notifications_clear_description'.tr,
            confirmLabel: 'notifications_clear_action'.tr,
            isDestructive: true,
          ),
        ),
      ),
      body: EmployerPageContent(
        child: Obx(() {
          final loading = controller.isLoading;
          final items = controller.notifications.toList();
          final Widget? status = controller.isError
              ? AppErrorWidget(
                  message: controller.errorMessage,
                  onRetry: controller.loadNotifications,
                )
              : controller.isEmpty
              ? EmptyStateWidget(
                  icon: Icons.notifications_off_outlined,
                  message: TKeys.noNotificationsYet.tr,
                )
              : null;
          final list = CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Text(
                    TKeys.notificationsIntro.tr,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ),
              ),
              if (!loading && status != null)
                SliverToBoxAdapter(child: status)
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList.separated(
                    itemCount: loading ? 6 : items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      if (loading) return const _NotificationPlaceholder();
                      final item = items[i];
                      return _NotificationTile(
                        notif: item,
                        onTap: () => controller.markRead(item.id),
                      );
                    },
                  ),
                ),
            ],
          );
          if (loading || status != null) return list;
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: controller.loadNotifications,
            child: list,
          );
        }),
      ),
    );
  }
}

class _NotificationPlaceholder extends StatelessWidget {
  const _NotificationPlaceholder();

  @override
  Widget build(BuildContext context) => const EmployerPanel(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShimmerLoader(height: 44, width: 44, borderRadius: 22),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              ShimmerLoader(height: 14, borderRadius: 6),
              ShimmerLoader(height: 12, borderRadius: 6),
              ShimmerLoader(height: 10, width: 80, borderRadius: 6),
            ],
          ),
        ),
      ],
    ),
  );
}

class _NotificationTile extends StatelessWidget {
  final NotificationModel notif;
  final VoidCallback onTap;
  const _NotificationTile({required this.notif, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isUnread = !notif.isRead;
    final notice = JobActivityNotice.fromPayload({
      ...notif.actionData,
      if (notif.type.isNotEmpty) 'type': notif.type,
    }, AccountType.employer);
    final title = notice?.title ?? notif.title;
    final message =
        notice?.messageWithJob(
          notif.actionData['job_title']?.toString() ?? '',
        ) ??
        notif.message;
    final timestamp = notif.timeAgo ?? notif.createdAtDisplay ?? '';
    return EmployerPanel(
      onTap: onTap,
      color: isUnread ? AppColors.aboutPeach : null,
      borderColor: isUnread ? AppColors.primary.withValues(alpha: 0.25) : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _NotifAvatar(imageUrl: notif.imageUrl, type: notif.type),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                if (message.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ],
                if (timestamp.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    timestamp,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isUnread) ...[
            const SizedBox(width: 8),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(dimension: 8),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NotifAvatar extends StatelessWidget {
  final String? imageUrl;
  final String type;
  const _NotifAvatar({this.imageUrl, required this.type});

  @override
  Widget build(BuildContext context) {
    final image = imageUrl;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.10),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: image == null || image.isEmpty
          ? _icon()
          : CachedNetworkImage(
              imageUrl: image,
              fit: BoxFit.cover,
              placeholder: (_, _) => _icon(),
              errorWidget: (_, _, _) => _icon(),
            ),
    );
  }

  Widget _icon() {
    final icon = switch (type) {
      'platform' => Icons.campaign_rounded,
      'application' => Icons.person_add_alt_1_rounded,
      'shortlist' => Icons.star_rounded,
      'interview' => Icons.event_rounded,
      _ => Icons.notifications_rounded,
    };
    return Icon(icon, size: 22, color: AppColors.primary);
  }
}
