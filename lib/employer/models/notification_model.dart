import '../../shared/notification_inbox.dart';

class NotificationModel {
  final String id; // stored as String but parsed from int
  final String title;
  final String message;
  final String type;
  final Map<String, dynamic> actionData;
  final String? imageUrl;
  final String? timeAgo;
  final String? createdAtDisplay;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    this.actionData = const {},
    this.imageUrl,
    this.timeAgo,
    this.createdAtDisplay,
    this.isRead = false,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: (json['id'] ?? '').toString(),
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? json['body'] as String? ?? '',
      type: json['type'] as String? ?? '',
      actionData: decodeNotificationActionData(json['action_data']),
      imageUrl: json['image_url'] as String?,
      timeAgo: json['time_ago'] as String?,
      createdAtDisplay: json['created_at_display'] as String?,
      isRead: notificationFlag(json['is_read']) ?? (json['read_at'] != null),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      title: title,
      message: message,
      type: type,
      actionData: actionData,
      imageUrl: imageUrl,
      timeAgo: timeAgo,
      createdAtDisplay: createdAtDisplay,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}

class DashboardModel {
  final int totalActiveJobs;
  final int totalInactiveJobs;
  final int totalUserRequestedJobs;
  final int totalHiredStaff;

  const DashboardModel({
    this.totalActiveJobs = 0,
    this.totalInactiveJobs = 0,
    this.totalUserRequestedJobs = 0,
    this.totalHiredStaff = 0,
  });

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    return DashboardModel(
      totalActiveJobs: _asInt(json['total_active_jobs']),
      totalInactiveJobs: _asInt(
        json['total_inactive_jobs'] ?? json['inactive_jobs'],
      ),
      totalUserRequestedJobs: _asInt(
        json['total_user_requested_jobs'] ??
            json['user_requested_jobs'] ??
            json['total_job_requests'] ??
            json['job_requests'],
      ),
      totalHiredStaff: _asInt(
        json['total_hired_staff'] ??
            json['hired_staff'] ??
            json['hired_applicants'],
      ),
    );
  }

  DashboardModel copyWith({
    int? totalActiveJobs,
    int? totalInactiveJobs,
    int? totalUserRequestedJobs,
    int? totalHiredStaff,
  }) {
    return DashboardModel(
      totalActiveJobs: totalActiveJobs ?? this.totalActiveJobs,
      totalInactiveJobs: totalInactiveJobs ?? this.totalInactiveJobs,
      totalUserRequestedJobs:
          totalUserRequestedJobs ?? this.totalUserRequestedJobs,
      totalHiredStaff: totalHiredStaff ?? this.totalHiredStaff,
    );
  }
}
