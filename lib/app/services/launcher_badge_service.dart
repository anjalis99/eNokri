import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;

import '../../core/session/account_type.dart';
import '../../core/session/session_manager.dart';
import '../../employer/constants/api_constants.dart';
import '../../employer/core/app_config.dart';
import '../../employer/storage/app_preferences.dart';
import '../../shared/notification_inbox.dart';
import '../data/api_config.dart';
import '../data/user_storage.dart';

typedef _BadgeAccount = ({AccountType role, String authorization});

/// Android launchers derive their badge from active notifications. Publish one
/// silent notification whose number comes from the active account's inbox.
class LauncherBadgeService {
  LauncherBadgeService._();

  static const _notificationId = 0x4F484F01;
  static const _refreshPort = 'ohoenokri_launcher_badge_refresh';
  static final _notifications = FlutterLocalNotificationsPlugin();

  static _BadgeAccount? _account;
  static int _revision = 0;
  static Future<bool> Function(AccountType role)? _refreshActiveInbox;
  static ({_BadgeAccount account, int count})? _inboxTotal;

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static _BadgeAccount? get _activeAccount {
    switch (SessionManager.activeType) {
      case AccountType.user:
        final user = UserStorage();
        if (user.isLoggedIn && user.token.isNotEmpty) {
          return (
            role: AccountType.user,
            authorization: '${user.tokenType} ${user.token}',
          );
        }
      case AccountType.employer:
        final token = AppPreferences.getToken();
        if (AppPreferences.isLoggedIn() && token != null && token.isNotEmpty) {
          return (role: AccountType.employer, authorization: 'Bearer $token');
        }
      case null:
        break;
    }
    return null;
  }

  static void start({required Future<bool> Function(AccountType role) refreshActiveInbox}) {
    if (!_isAndroid) return;
    _refreshActiveInbox = refreshActiveInbox;

    final requests = ReceivePort();
    IsolateNameServer.removePortNameMapping(_refreshPort);
    IsolateNameServer.registerPortWithName(requests.sendPort, _refreshPort);
    requests.listen((reply) {
      if (reply is SendPort) reply.send(true);
      unawaited(refresh());
    });

    void onSessionChange() {
      if (_activeAccount != _account) unawaited(refresh());
    }

    GetStorage().listen(onSessionChange);
    GetStorage(SessionManager.employerBox).listen(onSessionChange);
    AppLifecycleListener(onResume: () => unawaited(refresh()));
    unawaited(refresh());
  }

  static Future<bool> _refreshInMainIsolate() async {
    final port = IsolateNameServer.lookupPortByName(_refreshPort);
    if (port == null) return false;

    final reply = ReceivePort();
    try {
      port.send(reply.sendPort);
      await reply.first.timeout(const Duration(milliseconds: 500));
      return true;
    } on TimeoutException {
      return false;
    } finally {
      reply.close();
    }
  }

  static Future<void> refreshInBackground() async {
    if (!_isAndroid || await _refreshInMainIsolate()) return;
    try {
      await GetStorage.init();
      await GetStorage.init(SessionManager.employerBox);
      await _refresh(inBackground: true);
    } catch (error) {
      debugPrint('Launcher badge background sync failed: ${error.runtimeType}');
    }
  }

  static Future<void> refresh() async {
    final account = _activeAccount;
    final syncInbox = _refreshActiveInbox;
    final revision = _revision;
    if (account != null && syncInbox != null && await syncInbox(account.role)) {
      final total = _inboxTotal;
      if (total != null && total.account == account && _activeAccount == account) {
        if (revision == _revision) await updateFromInbox(account.role, total.count);
        return;
      }
      // The controller has not received a valid total yet.
      if (_activeAccount != account) return;
    }
    await _refresh(inBackground: false);
  }

  static Future<void> _refresh({required bool inBackground}) async {
    if (!_isAndroid) return;

    final account = _activeAccount;
    final accountChanged = account != _account;
    if (accountChanged) _inboxTotal = null;
    _account = account;
    final revision = ++_revision;

    try {
      if (!inBackground && accountChanged) {
        await _notifications.cancel(_notificationId);
      }
      final count = account == null ? 0 : await _fetchUnreadCount(account);
      // The UI isolate may have started while the background request ran.
      if (inBackground && await _refreshInMainIsolate()) return;
      if (revision != _revision || account != _activeAccount || count == null) {
        return;
      }

      await _showCount(count);
    } catch (error) {
      debugPrint('Launcher badge sync failed: ${error.runtimeType}');
    }
  }

  static Future<void> updateFromInbox(AccountType role, int count) async {
    final account = _activeAccount;
    if (!_isAndroid || account == null || account.role != role) return;
    _account = account;
    _inboxTotal = (account: account, count: count);
    _revision++;
    try {
      await _showCount(count);
    } catch (error) {
      debugPrint('Launcher badge display failed: ${error.runtimeType}');
    }
  }

  static Future<void> _showCount(int count) async {
    if (count <= 0) {
      await _notifications.cancel(_notificationId);
      return;
    }

    await _notifications.show(
      _notificationId,
      'OhoEnokri',
      '$count unread notification${count == 1 ? '' : 's'}',
      NotificationDetails(
        android: AndroidNotificationDetails(
          'oho_unread_notifications',
          'Unread notifications',
          icon: '@mipmap/ic_launcher',
          importance: Importance.low,
          priority: Priority.low,
          playSound: false,
          enableVibration: false,
          onlyAlertOnce: true,
          showWhen: false,
          autoCancel: false,
          visibility: NotificationVisibility.private,
          number: count,
        ),
      ),
      payload: 'unread_notifications',
    );
  }

  static Future<int?> _fetchUnreadCount(_BadgeAccount account) async {
    // Use a read-only request here. The app API clients can change the session
    // or navigate on 401, which a background badge refresh cannot do.
    final uri = switch (account.role) {
      AccountType.user => Uri.parse(
        '${ApiConfig().baseUrl}${ApiConfig.notificationsEndpoint(perPage: 1)}',
      ),
      AccountType.employer => Uri.parse(
        '${AppConfig.baseUrl}${ApiConstants.notifications}',
      ).replace(queryParameters: const {'page': '1', 'per_page': '1'}),
    };
    final response = await http
        .get(
          uri,
          headers: {
            'Accept': 'application/json',
            'Authorization': account.authorization,
          },
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode == 401) return 0;
    if (response.statusCode != 200) return null;

    final json = jsonDecode(response.body);
    if (json is! Map || notificationFlag(json['success']) == false) return null;
    return notificationUnreadCount(json);
  }
}
