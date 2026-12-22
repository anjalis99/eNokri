import 'dart:async';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../core/session/account_type.dart';
import '../../core/session/session_manager.dart';
import '../../shared/notification_inbox.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/notification_model.dart';
import '../routes/app_pages.dart';
import '../services/launcher_badge_service.dart';
import '../utils/app_utils.dart';

class _NotificationGone implements Exception {
  const _NotificationGone();
}

class NotificationController extends GetxController {
  final _api = ApiService();
  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;
  final RxString errorMessage = ''.obs;
  void Function()? _stopSessionListener;
  int _listLoads = 0;

  String? get _session => SessionManager.notificationOwnerId(AccountType.user);
  late final _inbox = NotificationInbox<NotificationModel>(
    sessionKey: () => _session,
    fetch: _fetch,
    idOf: (item) => item.id.toString(),
    isRead: (item) => item.isRead,
    asRead: (item) => item.copyWith(isRead: true),
    readOnServer: (id) => _write(ApiConfig.notificationReadEndpoint(int.parse(id))),
    readAllOnServer: () => _write(ApiConfig.notificationsReadAllEndpoint),
    onCount: (count) => unawaited(LauncherBadgeService.updateFromInbox(AccountType.user, count)),
  );

  RxList<NotificationModel> get notifications => _inbox.items;
  RxInt get unreadCount => _inbox.unread;

  @override
  void onInit() {
    super.onInit();
    _stopSessionListener = GetStorage().listen(() {
      if (!_inbox.syncSession()) return;
      _listLoads = 0;
      isLoading.value = false;
      hasError.value = false;
      errorMessage.value = '';
      if (_session != null) unawaited(fetchUnreadCount());
    });
    if (Get.currentRoute != Routes.notifications) unawaited(fetchUnreadCount());
  }

  @override
  void onClose() {
    _stopSessionListener?.call();
    _inbox.dispose();
    super.onClose();
  }

  Future<NotificationPage<NotificationModel>> _fetch(int perPage) async {
    final response = await _api.getWithAuthStatus(
      ApiConfig.notificationsEndpoint(perPage: perPage),
    );
    final body = response.body;
    if (!response.isSuccess || notificationFlag(body['success']) == false) {
      throw StateError(AppUtils.apiErrorMessage(body));
    }
    return parseNotificationPage(
      body,
      perPage: perPage,
      fromJson: NotificationModel.fromJson,
      isRead: (item) => item.isRead,
    );
  }

  Future<void> _write(String endpoint) async {
    final response = await _api.postWithAuthStatus(endpoint);
    if (response.statusCode == 404 && endpoint != ApiConfig.notificationsReadAllEndpoint) {
      throw const _NotificationGone();
    }
    if (!response.isSuccess || notificationFlag(response.body['success']) == false) {
      throw StateError(AppUtils.apiErrorMessage(response.body));
    }
  }

  RxBool get clearing => _inbox.clearing;
  String? get clearSession => _session;

  Future<bool> clearAll() => _inbox.clearAll(
    write: () async {
      final response = await _api.postWithAuthStatus(
        ApiConfig.notificationsClearAllEndpoint,
        body: {'confirm': true},
      );
      if (response.statusCode == 422) throw NotificationClearFailure.confirmation;
      if (response.statusCode == 403) throw NotificationClearFailure.forbidden;
      final count = notificationUnreadCount(response.body);
      if (!response.isSuccess ||
          notificationFlag(response.body['success']) != true ||
          count == null) {
        throw StateError(AppUtils.apiErrorMessage(response.body));
      }
      return count;
    },
    fetchUnread: () async {
      final response = await _api.getWithAuthStatus(
        ApiConfig.notificationsUnreadEndpoint,
      );
      return response.isSuccess ? notificationUnreadCount(response.body) : null;
    },
  );

  Future<void> fetchUnreadCount() async {
    try {
      await _inbox.refresh();
    } catch (_) {
      // Keep the last known count while the network is unavailable.
    }
  }

  Future<void> markRead(NotificationModel item) async {
    final session = _session;
    try {
      await _inbox.markRead(item.id.toString());
    } on _NotificationGone {
      if (!isClosed && session == _session) await fetchNotifications();
    } catch (e) {
      if (!isClosed && session == _session) {
        AppUtils.showError(AppUtils.sanitizeErrorMessage(e.toString()));
      }
    }
  }

  Future<void> openAndMarkAllRead() => _load(_inbox.markAllAndRefresh);

  Future<void> fetchNotifications() => _load(() => _inbox.refresh(full: true));

  Future<void> _load(Future<void> Function() refresh) async {
    final session = _session;
    if (isClosed || session == null) return;
    _listLoads++;
    if (notifications.isEmpty) isLoading.value = true;
    hasError.value = false;
    try {
      await refresh();
    } catch (e) {
      if (!isClosed && _session == session) {
        final message = AppUtils.sanitizeErrorMessage(e.toString());
        if (notifications.isEmpty) {
          errorMessage.value = message;
          hasError.value = true;
        } else {
          AppUtils.showError(message);
        }
      }
    } finally {
      if (!isClosed && _session == session) {
        _listLoads--;
        if (_listLoads == 0) isLoading.value = false;
      }
    }
  }
}
