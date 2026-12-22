import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../core/session/account_type.dart';
import '../../../shared/clear_notifications_action.dart';
import '../../../shared/job_activity_notice.dart';
import 'notifications_controller.dart';
import '../../models/notification_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_navigator.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/shimmer_loader.dart';
import '../../localization/translation_keys.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationsController controller =
      Get.find<NotificationsController>();

  @override
  void initState() {
    super.initState();
    // Rx updates rebuild the dashboard bell badge; not allowed mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.openAndMarkAllRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.screenBackground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: GestureDetector(
          onTap: () => AppNavigator.back(),
          child: Icon(Icons.arrow_back_ios_new_rounded,
              size: 20.sp, color: AppColors.textPrimaryLight),
        ),
        title: Text(TKeys.notifications.tr,
            style: AppTextStyles.heading4
                .copyWith(color: AppColors.textPrimaryLight)),
        centerTitle: true,
        actions: [
          ClearNotificationsAction(
            clearing: controller.clearing,
            sessionKey: () => controller.clearSession,
            onClear: controller.clearAll,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 0),
            child: Text(
              TKeys.notificationsIntro.tr,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondaryLight,
                height: 1.4,
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
        if (controller.isLoading) return _ShimmerList();
        if (controller.isError) {
          return AppErrorWidget(
            message: controller.errorMessage,
            onRetry: controller.loadNotifications,
          );
        }
        if (controller.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.notifications_off_outlined,
            message: TKeys.noNotificationsYet.tr,
          );
        }
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: controller.loadNotifications,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(vertical: 8.h),
            itemCount: controller.notifications.length,
            separatorBuilder: (_, __) =>
                Divider(height: 1, color: AppColors.dividerLight),
            itemBuilder: (_, i) {
              final notif = controller.notifications[i];
              return _NotificationTile(
                notif: notif,
                onTap: () => controller.markRead(notif.id),
              );
            },
          ),
        );
            }),
          ),
        ],
      ),
    );
  }
}

class _ShimmerList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      itemCount: 8,
      separatorBuilder: (_, __) =>
          Divider(height: 1, color: AppColors.dividerLight),
      itemBuilder: (_, __) => Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShimmerLoader(height: 44, width: 44, borderRadius: 22),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerLoader(height: 14, borderRadius: 6),
                  SizedBox(height: 6.h),
                  ShimmerLoader(height: 12, borderRadius: 6),
                  SizedBox(height: 4.h),
                  SizedBox(
                      width: 80.w,
                      child: ShimmerLoader(height: 10, borderRadius: 6)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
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
    final message = notice?.messageWithJob(
          notif.actionData['job_title']?.toString() ?? '',
        ) ??
        notif.message;
    return InkWell(
      onTap: onTap,
      splashColor: AppColors.primaryLight.withValues(alpha: 0.3),
      child: Container(
        color: isUnread
            ? AppColors.primaryLight.withValues(alpha: 0.18)
            : Colors.white,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _NotifAvatar(imageUrl: notif.imageUrl, type: notif.type),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight:
                          isUnread ? FontWeight.w600 : FontWeight.w500,
                      color: AppColors.textPrimaryLight,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (message.isNotEmpty) ...[
                    SizedBox(height: 3.h),
                    Text(
                      message,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  SizedBox(height: 5.h),
                  Text(
                    notif.timeAgo ?? notif.createdAtDisplay ?? '',
                    style: TextStyle(
                        fontSize: 11.sp, color: AppColors.textHintLight),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            if (isUnread)
              Padding(
                padding: EdgeInsets.only(top: 6.h),
                child: Container(
                  width: 8.w,
                  height: 8.w,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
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
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    return Container(
      width: 44.w,
      height: 44.w,
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.5),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: hasImage
          ? CachedNetworkImage(
              imageUrl: imageUrl!,
              fit: BoxFit.cover,
              placeholder: (_, __) => _icon(),
              errorWidget: (_, __, ___) => _icon(),
            )
          : _icon(),
    );
  }

  Widget _icon() {
    final ic = switch (type) {
      'platform' => Icons.campaign_rounded,
      'application' => Icons.person_add_alt_1_rounded,
      'shortlist' => Icons.star_rounded,
      'interview' => Icons.event_rounded,
      _ => Icons.notifications_rounded,
    };
    return Icon(ic, size: 22.sp, color: AppColors.primary);
  }
}
