import 'dart:async';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../../app/services/launcher_badge_service.dart';
import '../../../core/session/account_type.dart';
import '../../../core/session/session_manager.dart';
import '../../../shared/notification_inbox.dart';
import '../../core/base_controller.dart';
import '../../models/common_response_model.dart';
import '../../models/notification_model.dart';
import '../../network/api_exception.dart';
import '../../repositories/profile_repository.dart';
import '../../routes/app_routes.dart';
import '../../storage/app_preferences.dart';

class NotificationsController extends BaseController {
  static NotificationsController get to => Get.find();

  final _repo = ProfileRepository();
  final _stopSessionListeners = <void Function()>[];

  String? get _session => SessionManager.notificationOwnerId(AccountType.employer);
  late final _inbox = NotificationInbox<NotificationModel>(
    sessionKey: () => _session,
    fetch: (perPage) => _repo.getNotifications(perPage: perPage),
    idOf: (item) => item.id,
    isRead: (item) => item.isRead,
    asRead: (item) => item.copyWith(isRead: true),
    readOnServer: (id) => _write(_repo.markNotificationRead(id)),
    readAllOnServer: () => _write(_repo.markAllNotificationsRead()),
    onCount: (count) => unawaited(LauncherBadgeService.updateFromInbox(AccountType.employer, count)),
  );

  List<NotificationModel> get notifications => _inbox.items;
  int get unreadCount => _inbox.unread.value;

  @override
  void onInit() {
    super.onInit();
    void sessionChanged() {
      if (!_inbox.syncSession()) return;
      setIdle();
      if (_session != null) unawaited(refreshUnreadCount());
    }
    _stopSessionListeners.add(GetStorage().listen(sessionChanged));
    _stopSessionListeners.add(GetStorage(SessionManager.employerBox).listen(sessionChanged));
    if (Get.currentRoute != AppRoutes.notifications) unawaited(refreshUnreadCount());
  }

  @override
  void onClose() {
    for (final stop in _stopSessionListeners) {
      stop();
    }
    _inbox.dispose();
    super.onClose();
  }

  Future<void> _write(Future<CommonResponseModel<void>> request) async {
    final result = await request;
    if (!result.success) throw ApiException.unknown(result.message);
  }

  RxBool get clearing => _inbox.clearing;
  String? get clearSession => _session;

  Future<bool> clearAll() async {
    final session = _session;
    try {
      return await _inbox.clearAll(
        write: () {
          final token = AppPreferences.getToken();
          if (token == null || token.isEmpty) throw ApiException.unauthorized();
          return _repo.clearAllNotifications(token);
        },
        fetchUnread: _repo.getNotificationUnreadCount,
      );
    } on ApiException catch (error) {
      if (error.statusCode == 422) throw NotificationClearFailure.confirmation;
      if (error.statusCode == 403) throw NotificationClearFailure.forbidden;
      rethrow;
    } finally {
      if (!isClosed && session != null && session == _session) {
        notifications.isEmpty ? setEmpty() : setSuccess();
      }
    }
  }

  Future<void> loadNotifications() => _load(() => _inbox.refresh(full: true));

  Future<void> refreshUnreadCount() async {
    try {
      await _inbox.refresh();
    } catch (_) {
      // Keep the last known count while the network is unavailable.
    }
  }

  Future<void> markRead(String id) async {
    final session = _session;
    try {
      await _inbox.markRead(id);
    } catch (e) {
      if (isClosed || session != _session) return;
      if (e is ApiException && e.type == ApiExceptionType.notFound) {
        await loadNotifications();
      } else {
        showError(e.toString());
      }
    }
  }

  Future<void> openAndMarkAllRead() => _load(_inbox.markAllAndRefresh);

  Future<void> _load(Future<void> Function() refresh) async {
    final session = _session;
    if (isClosed || session == null) return;
    if (notifications.isEmpty) setLoading();
    try {
      await refresh();
      if (!isClosed && session == _session) {
        notifications.isEmpty ? setEmpty() : setSuccess();
      }
    } catch (e) {
      if (!isClosed && session == _session) {
        if (notifications.isEmpty) {
          handleException(e);
        } else {
          setSuccess();
          showError(e.toString());
        }
      }
    }
  }
}
