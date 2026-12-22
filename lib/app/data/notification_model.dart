import '../../shared/notification_inbox.dart';

class NotificationModel {
  final int id;
  final int? platformNotificationId;
  final bool isBroadcast;
  final String type;
  final String title;
  final String message;
  final String? imageUrl;
  final String actionType;
  final Map<String, dynamic> actionData;
  final bool isRead;
  final String? readAt;
  final String createdAt;
  final String createdAtDisplay;
  final String timeAgo;

  NotificationModel({
    required this.id,
    this.platformNotificationId,
    required this.isBroadcast,
    required this.type,
    required this.title,
    required this.message,
    this.imageUrl,
    required this.actionType,
    required this.actionData,
    required this.isRead,
    this.readAt,
    required this.createdAt,
    required this.createdAtDisplay,
    required this.timeAgo,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: int.parse(json['id'].toString()),
      platformNotificationId: int.tryParse(json['platform_notification_id']?.toString() ?? ''),
      isBroadcast: notificationFlag(json['is_broadcast']) ?? false,
      type: json['type'] as String? ?? '',
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      imageUrl: json['image_url'] as String?,
      actionType: json['action_type'] as String? ?? '',
      actionData: decodeNotificationActionData(json['action_data']),
      isRead: notificationFlag(json['is_read']) ?? (json['read_at'] != null),
      readAt: json['read_at'] as String?,
      createdAt: json['created_at'] as String? ?? '',
      createdAtDisplay: json['created_at_display'] as String? ?? '',
      timeAgo: json['time_ago'] as String? ?? '',
    );
  }

  NotificationModel copyWith({bool? isRead, String? readAt}) {
    return NotificationModel(
      id: id,
      platformNotificationId: platformNotificationId,
      isBroadcast: isBroadcast,
      type: type,
      title: title,
      message: message,
      imageUrl: imageUrl,
      actionType: actionType,
      actionData: actionData,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
      createdAtDisplay: createdAtDisplay,
      timeAgo: timeAgo,
    );
  }
}

class NotificationPagination {
  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;
  final bool hasMore;

  NotificationPagination({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
    required this.hasMore,
  });

  factory NotificationPagination.fromJson(Map<String, dynamic> json) {
    return NotificationPagination(
      currentPage: json['current_page'] as int? ?? 1,
      perPage: json['per_page'] as int? ?? 20,
      total: json['total'] as int? ?? 0,
      lastPage: json['last_page'] as int? ?? 1,
      hasMore: json['has_more'] as bool? ?? false,
    );
  }
}
