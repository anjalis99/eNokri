import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get_storage/get_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'firebase_options.dart';
import 'launcher_badge_service.dart';
import '../controllers/home_controller.dart';
import '../controllers/my_job_requests_controller.dart';
import '../controllers/my_jobs_controller.dart';
import '../controllers/notification_controller.dart';
import '../routes/app_pages.dart';
import '../../core/session/account_type.dart';
import '../../core/session/session_manager.dart';
import '../../employer/modules/main/main_controller.dart';
import '../../employer/modules/notifications/notifications_controller.dart';
import '../../employer/routes/app_routes.dart';
import '../../shared/job_activity_notice.dart';
import '../../shared/notification_inbox.dart';

/// Background message handler - MUST be a top-level function
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(
    RemoteMessage message) async {
  // FCM displays the tray notification when the app is in the background.
  await LauncherBadgeService.refreshInBackground();
}

class PushNotificationService {
  static final FirebaseMessaging _firebaseMessaging =
      FirebaseMessaging.instance;
  
  static late FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin;
  
  static const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'oho_alerts_no_badge',
    'High Importance Notifications',
    description: 'This channel is used for important notifications.',
    importance: Importance.high,
    playSound: true,
    showBadge: false,
  );

  static String? fcmToken;
  static Future<void>? _initialization;
  static Future<String?>? _tokenRequest;
  static final _deliveries = NotificationDeliveryWindow();
  static final _localAlertIds = <int>{};
  static ({AccountType role, String key})? _pendingInbox;
  static ({String jobId, String applicationId})? _pendingApplication;
  static String? _alertSession;
  static Timer? _inboxRetry;
  static bool _openingInbox = false;

  static Future<void> initialize() => _initialization ??= _initialize();

  static Future<void> _initialize() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      _tokenRequest = _loadToken();
      _firebaseMessaging.onTokenRefresh.listen((token) => fcmToken = token);

      flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
      await flutterLocalNotificationsPlugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          _handleLocalNotificationTap(response.payload);
        },
      );

      LauncherBadgeService.start(refreshActiveInbox: _syncActiveInbox);
      _alertSession = _activeSession?.key;
      GetStorage().listen(_onSessionChanged);
      GetStorage(SessionManager.employerBox).listen(_onSessionChanged);

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _firebaseMessaging.setForegroundNotificationPresentationOptions(
          alert: false,
          badge: false,
          sound: false,
        );
      }
      FirebaseMessaging.onMessage.listen(_onForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        if (_matchesActiveRole(message)) {
          _refreshSeekerApplications(message);
          _handleNotificationTap(message.data);
        }
      });
      unawaited(_requestPermissions());
      await _openLaunchNotification();
    } catch (error) {
      debugPrint('Notification setup failed: ${error.runtimeType}');
    }
  }

  static ({AccountType role, String key})? get _activeSession {
    final role = SessionManager.activeType;
    if (role == null) return null;
    final key = SessionManager.notificationSessionKey(role);
    return key == null ? null : (role: role, key: key);
  }

  static void _onSessionChanged() {
    final key = _activeSession?.key;
    if (key == _alertSession) return;
    _alertSession = key;
    _inboxRetry?.cancel();
    _deliveries.clear();
    if (_pendingInbox?.key != key) _pendingInbox = null;
    final ids = _localAlertIds.toList();
    _localAlertIds.clear();
    unawaited(_clearLocalAlerts(ids));
  }

  static Future<void> _clearLocalAlerts(List<int> ids) async {
    try {
      for (final id in ids) {
        await flutterLocalNotificationsPlugin.cancel(id);
      }
    } catch (error) {
      debugPrint('Notification cleanup failed: ${error.runtimeType}');
    }
  }

  static Future<void> _requestPermissions() async {
    try {
      await _firebaseMessaging.requestPermission();
    } catch (error) {
      debugPrint('Notification permission request failed: ${error.runtimeType}');
    }
  }

  static Future<String?> _loadToken() async {
    try {
      return fcmToken = await _firebaseMessaging.getToken();
    } catch (error) {
      debugPrint('FCM token request failed: ${error.runtimeType}');
      return null;
    }
  }

  /// OTP already sends fcm_id. Give an in-flight startup token request a
  /// short window to finish without making notifications a login dependency.
  static Future<String> tokenForAuth() async {
    final token = fcmToken;
    if (token != null) return token;
    final request = _tokenRequest;
    if (request == null) return '';
    try {
      return await request.timeout(const Duration(seconds: 2)) ?? '';
    } on TimeoutException {
      return '';
    }
  }

  static Future<void> _openLaunchNotification() async {
    final message = await _firebaseMessaging.getInitialMessage();
    if (message != null) {
      if (_matchesActiveRole(message)) _handleNotificationTap(message.data);
      return;
    }
    final details = await flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp == true) {
      _handleLocalNotificationTap(details?.notificationResponse?.payload);
    }
  }

  static bool _matchesActiveRole(RemoteMessage message) {
    final role = _activeSession?.role;
    if (role == null) return false;
    final target = message.data['account_type']?.toString().trim().toLowerCase();
    final recipient = (message.data['recipient_id'] ??
            message.data[role == AccountType.user
                ? 'recipient_user_id'
                : 'recipient_employer_id'])
        ?.toString()
        .trim();
    if (recipient != null &&
        recipient.isNotEmpty &&
        SessionManager.notificationOwnerId(role) != '${role.name}:$recipient') {
      return false;
    }
    return switch (target) {
      'user' || 'job_seeker' => role == AccountType.user,
      'employer' || 'provider' => role == AccountType.employer,
      _ => true,
    };
  }

  static void _onForegroundMessage(RemoteMessage message) {
    final session = _activeSession;
    if (session == null || !_matchesActiveRole(message)) return;
    final notificationId = message.data['notification_id']?.toString();
    if (!_deliveries.accept(
      session.key,
      notificationId: notificationId,
      messageId: message.messageId,
    )) {
      return;
    }
    if (session.role == AccountType.employer &&
        Get.isRegistered<MainController>() &&
        JobActivityNotice.fromPayload(message.data, session.role) ==
            JobActivityNotice.replied) {
      final data = message.data;
      Get.find<MainController>().queueCandidateReply(
        jobId: (data['job_id'] ?? data['jobId'])?.toString().trim() ?? '',
        applicationId: (data['application_id'] ?? data['applicationId'])
                ?.toString()
                .trim() ??
            '',
        jobTitle: data['job_title']?.toString() ?? '',
      );
    }
    _maybeRefreshEmployerJobActivity(message);
    _refreshSeekerApplications(message);
    _refreshNotificationBell(session.role);
    _inboxRetry?.cancel();
    _inboxRetry = Timer(const Duration(seconds: 2), () {
      if (_activeSession == session) {
        _refreshNotificationBell(session.role);
        _refreshSeekerApplications(message);
      }
    });
    _maybeRefreshNewJobsBadge(message);
    unawaited(showNotification(message));
  }

  /// Show local notification (needed for foreground; FCM auto-shows only in background)
  static Future<void> showNotification(RemoteMessage message) async {
    final session = _activeSession;
    if (session == null || !_matchesActiveRole(message)) return;
    final owner = SessionManager.notificationOwnerId(session.role);
    if (owner == null) return;
    try {
      final notification = message.notification;
      final data = message.data;

      final notice = JobActivityNotice.fromPayload(data, session.role);
      final jobTitle = data['job_title']?.toString() ?? '';
      final title = notice?.title ??
          notification?.title ??
          data['title']?.toString() ??
          data['notification_title']?.toString();
      final body = notice?.messageWithJob(jobTitle) ??
          notification?.body ??
          data['body']?.toString() ??
          data['message']?.toString() ??
          data['notification_body']?.toString();

      if (title == null && body == null) {
        return;
      }

      final key = (message.data['notification_id'] ?? message.messageId ??
          DateTime.now().microsecondsSinceEpoch).toString();
      final id = key.codeUnits.fold(0, (hash, unit) => (hash * 31 + unit) & 0x7fffffff);
      _localAlertIds.add(id);

      await flutterLocalNotificationsPlugin.show(
        id,
        title ?? 'OhoEnokri',
        body ?? '',
        NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            channelShowBadge: channel.showBadge,
            icon: '@mipmap/ic_launcher',
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            visibility: NotificationVisibility.private,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: owner,
      );
    } catch (error) {
      debugPrint('Local notification failed: ${error.runtimeType}');
    }
  }

  static Future<bool> _syncActiveInbox(AccountType role) async {
    if (role == AccountType.employer && Get.isRegistered<NotificationsController>()) {
      await Get.find<NotificationsController>().refreshUnreadCount();
      return true;
    }
    if (role == AccountType.user && Get.isRegistered<NotificationController>()) {
      await Get.find<NotificationController>().fetchUnreadCount();
      return true;
    }
    return false;
  }

  static void _refreshNotificationBell(AccountType role) {
    if (role == AccountType.employer && Get.isRegistered<NotificationsController>()) {
      final inbox = Get.find<NotificationsController>();
      if (Get.currentRoute == AppRoutes.notifications) {
        unawaited(inbox.loadNotifications());
      } else {
        unawaited(inbox.refreshUnreadCount());
      }
    } else if (role == AccountType.user && Get.isRegistered<NotificationController>()) {
      final inbox = Get.find<NotificationController>();
      if (Get.currentRoute == Routes.notifications) {
        unawaited(inbox.fetchNotifications());
      } else {
        unawaited(inbox.fetchUnreadCount());
      }
    } else {
      unawaited(LauncherBadgeService.refresh());
    }
  }

  static void _refreshSeekerApplications(RemoteMessage message) {
    if (SessionManager.activeType != AccountType.user ||
        !Get.isRegistered<HomeController>()) {
      return;
    }
    unawaited(
      Get.find<HomeController>().refreshApplicationActivity(afterCurrent: true),
    );
    final data = message.data;
    final requestUpdate = data.containsKey('requirement_id') ||
        data.containsKey('user_requirement_id') ||
        data.containsKey('user_job_requirement_id') ||
        ['type', 'notification_type', 'event'].any(
          (field) => data[field]?.toString().toLowerCase().startsWith('job_request_') == true,
        );
    if (requestUpdate && Get.isRegistered<MyJobRequestsController>()) {
      unawaited(Get.find<MyJobRequestsController>().fetchRequests(silent: true));
    }
  }

  static void _maybeRefreshEmployerJobActivity(RemoteMessage message) {
    if (SessionManager.activeType != AccountType.employer ||
        Get.currentRoute != AppRoutes.main ||
        !Get.isRegistered<MainController>()) {
      return;
    }

    final data = message.data;
    final type = (data['type'] ?? data['notification_type'] ?? data['event'] ?? '')
        .toString()
        .toLowerCase();
    if (data.containsKey('job_id') ||
        data.containsKey('jobId') ||
        data.containsKey('application_id') ||
        data.containsKey('applicationId') ||
        type.contains('application') ||
        type.contains('applied') ||
        type.contains('shortlist') ||
        type.contains('hire')) {
      final jobId = (data['job_id'] ?? data['jobId'])?.toString().trim();
      Get.find<MainController>().refreshHomeJobActivity(
        notifiedJobId: jobId != null && jobId.isNotEmpty ? jobId : null,
      );
    }
  }

  /// Refresh the unread jobs snapshot when a job publication is reported.
  static void _maybeRefreshNewJobsBadge(RemoteMessage message) {
    if (SessionManager.activeType == AccountType.employer) return;
    if (!Get.isRegistered<HomeController>()) return;

    final data = message.data;
    final type = (data['type'] ??
            data['notification_type'] ??
            data['event'] ??
            '')
        .toString()
        .toUpperCase();
    if (JobActivityNotice.fromPayload(data, AccountType.user) != null ||
        data.containsKey('application_id') ||
        data.containsKey('applicationId') ||
        type.contains('APPLICATION')) {
      return;
    }
    final title = (message.notification?.title ?? '').toUpperCase();
    final body = (message.notification?.body ?? '').toUpperCase();

    final looksLikeNewJob = type.contains('NEW_JOB') ||
        type.contains('JOB_POSTED') ||
        type == 'JOB' ||
        data.containsKey('job_id') ||
        data.containsKey('category_id') ||
        data.containsKey('job_category_id') ||
        title.contains('NEW JOB') ||
        body.contains('NEW JOB');

    if (!looksLikeNewJob) return;
    unawaited(Get.find<HomeController>().refreshJobsBadgeNow());
  }

  static void _handleLocalNotificationTap(String? payload) {
    final role = _activeSession?.role;
    if (role == null || payload == null) return;
    // The launcher badge contains only a count and opens the current inbox.
    if (payload == 'unread_notifications' ||
        payload == SessionManager.notificationOwnerId(role)) {
      _handleNotificationTap();
    }
  }

  static void _handleNotificationTap([Map<String, dynamic>? data]) {
    _pendingApplication = null;
    if (data?['action_type'] == 'open_application') {
      final action = decodeNotificationActionData(data?['action_data']);
      final applicationId = (action['application_id'] ?? data?['application_id'])?.toString().trim() ?? '';
      final jobId = (action['job_id'] ?? data?['job_id'])?.toString().trim() ?? '';
      if ((int.tryParse(applicationId) ?? 0) > 0) {
        _pendingApplication = (jobId: jobId, applicationId: applicationId);
      }
    }
    _pendingInbox = _activeSession;
    openPendingInbox();
  }

  /// Called after the authenticated shell mounts if a cold-start tap arrived
  /// before navigation was ready.
  static void openPendingInbox() {
    final session = _pendingInbox;
    if (session == null || _openingInbox) return;
    if (_activeSession != session) {
      _pendingInbox = null;
      return;
    }
    final employer = session.role == AccountType.employer;
    final shellReady = employer
        ? Get.isRegistered<MainController>()
        : Get.isRegistered<HomeController>();
    if (!shellReady || Get.key.currentState == null) return;
    _pendingInbox = null;
    final route = employer ? AppRoutes.notifications : Routes.notifications;
    final application = _pendingApplication;
    _pendingApplication = null;
    if (Get.currentRoute == route && application == null) {
      _refreshNotificationBell(session.role);
      return;
    }
    _openingInbox = true;
    unawaited(_navigateToInbox(route, session, application));
  }

  static Future<void> _navigateToInbox(
    String route,
    ({AccountType role, String key}) session,
    ({String jobId, String applicationId})? application,
  ) async {
    try {
      if (application != null && _activeSession == session) {
        if (session.role == AccountType.employer &&
            (int.tryParse(application.jobId) ?? 0) > 0) {
          await Get.toNamed<void>(AppRoutes.applicationDetail, arguments: {
            'jobId': application.jobId,
            'applicationId': application.applicationId,
          });
          return;
        }
        if (session.role == AccountType.user &&
            Get.isRegistered<MyJobsController>()) {
          final jobs = Get.find<MyJobsController>();
          await jobs.fetchApplications();
          if (_activeSession != session) return;
          final record = jobs.applicationById(int.parse(application.applicationId));
          if (record != null) {
            await Get.toNamed<void>(Routes.myJobDetail, arguments: record);
            return;
          }
        }
      }
      if (_activeSession == session && Get.currentRoute != route) {
        await Get.toNamed<void>(route);
      }
    } finally {
      _openingInbox = false;
    }
  }

  /// Subscribe to a topic
  static Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      print('✅ Subscribed to topic: $topic');
    } catch (e) {
      print('❌ Error subscribing to topic: $e');
    }
  }

  /// Unsubscribe from a topic
  static Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      print('✅ Unsubscribed from topic: $topic');
    } catch (e) {
      print('❌ Error unsubscribing from topic: $e');
    }
  }

  /// Get FCM Token (public method)
  static String? getToken() => fcmToken;


}
