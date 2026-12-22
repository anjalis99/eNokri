import 'dart:convert';

import 'package:get/get.dart';

Map<String, dynamic> decodeNotificationActionData(Object? value) {
  if (value is String) {
    try {
      value = jsonDecode(value);
    } on FormatException {
      return const {};
    }
  }
  return value is Map<String, dynamic> ? value : const {};
}

/// The unread total belongs to the entire inbox, even when fetching one row.
int? notificationUnreadCount(Map response) {
  final data = response['data'];
  final nested = data is Map ? data['notifications'] : null;
  for (final raw in [
    if (data is Map) data['unread_count'],
    if (nested is Map) nested['unread_count'],
    response['unread_count'],
  ]) {
    final value = raw is num && raw.isFinite
        ? raw.toInt()
        : int.tryParse(raw?.toString().trim() ?? '');
    if (value != null) return value < 0 ? 0 : value;
  }
  return null;
}

bool? notificationFlag(Object? raw) => switch (raw?.toString().trim().toLowerCase()) {
  'true' || '1' => true,
  'false' || '0' => false,
  _ => null,
};

enum NotificationClearFailure { confirmation, forbidden }

typedef NotificationPage<T> = ({List<T> items, int? unreadCount});

NotificationPage<T> parseNotificationPage<T>(
  Map response, {
  required int perPage,
  required T Function(Map<String, dynamic>) fromJson,
  required bool Function(T) isRead,
}) {
  final data = response['data'];
  final root = data is Map ? data : response;
  final nested = root['notifications'];
  final pagingContainer = nested is Map ? nested : root;
  final rows = nested is List
      ? nested
      : pagingContainer['items'] ??
          (nested is Map ? nested['data'] : null) ??
          (data is List ? data : null);
  final items = <T>[];
  final ids = <String>{};
  if (rows is List) {
    for (final row in rows.whereType<Map>()) {
      final id = row['id']?.toString().trim();
      if (id == null || id.isEmpty || ids.contains(id)) continue;
      try {
        items.add(fromJson(Map<String, dynamic>.from(row)));
        ids.add(id);
      } on TypeError {
        // One malformed row must not discard the inbox or its global count.
      } on FormatException {
        continue;
      }
    }
  }
  final rawPagination = pagingContainer['pagination'] ?? root['pagination'];
  final pagination = rawPagination is Map ? rawPagination : null;
  final hasMore = notificationFlag(pagination?['has_more']);
  final lastPage = int.tryParse(
    (pagination?['last_page'] ?? pagingContainer['last_page'])?.toString() ??
        '',
  );
  final currentPage = int.tryParse(
    (pagination?['current_page'] ?? pagingContainer['current_page'])
            ?.toString() ??
        '',
  );
  final complete = rows is List &&
      (currentPage == null || currentPage == 1) &&
      (hasMore != null
          ? !hasMore
          : lastPage != null
              ? lastPage <= 1
              : rows.length < perPage);
  return (
    items: items,
    unreadCount: notificationUnreadCount(response) ??
        (complete ? items.where((item) => !isRead(item)).length : null),
  );
}

/// Recent foreground deliveries for the active account. The server still
/// owns the unread count, including messages without an identifiable push.
class NotificationDeliveryWindow {
  String? _session;
  final _keys = <String>{};

  bool accept(String session, {String? notificationId, String? messageId}) {
    if (_session != session) {
      _session = session;
      _keys.clear();
    }
    final incoming = {
      if (notificationId != null && notificationId.isNotEmpty) 'notification:$notificationId',
      if (messageId != null && messageId.isNotEmpty) 'message:$messageId',
    };
    final duplicate = incoming.any(_keys.contains);
    _keys.addAll(incoming);
    while (_keys.length > 256) {
      _keys.remove(_keys.first);
    }
    return !duplicate;
  }

  void clear() {
    _session = null;
    _keys.clear();
  }
}

/// Serializes reads and writes for one account so a pre-mutation response
/// cannot overwrite the result of a later mark-read action.
class NotificationInbox<T> {
  NotificationInbox({
    required this.sessionKey,
    required this.fetch,
    required this.idOf,
    required this.isRead,
    required this.asRead,
    required this.readOnServer,
    required this.readAllOnServer,
    this.onCount,
  });

  final String? Function() sessionKey;
  final Future<NotificationPage<T>> Function(int perPage) fetch;
  final String Function(T) idOf;
  final bool Function(T) isRead;
  final T Function(T) asRead;
  final Future<void> Function(String id) readOnServer;
  final Future<void> Function() readAllOnServer;
  final void Function(int count)? onCount;

  final items = <T>[].obs;
  final unread = 0.obs;
  final _refreshes = <bool, Future<void>>{};
  final _reads = <String, Future<void>>{};
  Future<void> _tail = Future<void>.value();
  String? _session;
  int _generation = 0;
  bool _closed = false;
  bool _hasUnreadCount = false;

  bool syncSession() {
    if (_closed) return false;
    final key = sessionKey();
    if (key == _session) return false;
    _session = key;
    _generation++;
    _tail = Future<void>.value();
    _refreshes.clear();
    _reads.clear();
    clearing.value = false;
    if (items.isNotEmpty) items.clear();
    unread.value = 0;
    _hasUnreadCount = false;
    return true;
  }

  void dispose() {
    _closed = true;
    _generation++;
  }

  Future<void> refresh({bool full = false}) {
    syncSession();
    if (_closed || _session == null) return Future<void>.value();
    final existing = _refreshes[true] ?? _refreshes[full];
    if (existing != null) return existing;

    final work = _enqueue((current) => _load(full, current));
    _refreshes[full] = work;
    return work.whenComplete(() {
      if (identical(_refreshes[full], work)) _refreshes.remove(full);
    });
  }

  Future<void> markRead(String id) {
    syncSession();
    if (_closed || _session == null || id.isEmpty) return Future<void>.value();
    return _read(id, (current) async {
      final index = items.indexWhere((item) => idOf(item) == id);
      if (index == -1 || isRead(items[index])) return;
      await readOnServer(id);
      if (!current()) return;
      items[index] = asRead(items[index]);
      _setCount(unread.value - 1);
    });
  }

  Future<void> markAllAndRefresh() {
    syncSession();
    if (_closed || _session == null) return Future<void>.value();
    return _read('', (current) async {
      try {
        await readAllOnServer();
        if (!current()) return;
        items.assignAll(items.map(asRead).toList());
        _setCount(0);
      } finally {
        if (current()) await _load(true, current);
      }
    });
  }

  final clearing = false.obs;

  Future<bool> clearAll({
    required Future<int> Function() write,
    required Future<int?> Function() fetchUnread,
  }) async {
    syncSession();
    if (_closed || _session == null || clearing.value) return false;
    final generation = _generation;
    clearing.value = true;
    var succeeded = false;
    try {
      await _enqueue((current) async {
        try {
          final count = await write();
          if (!current()) return;
          items.clear();
          _setCount(count);
          succeeded = true;
        } finally {
          // A transport error can happen after the server commits the clear.
          // Reconcile before enabling another attempt, keeping the last
          // snapshot if the server is still unreachable.
          if (current()) {
            try {
              await _load(true, current);
              if (current()) {
                final count = await fetchUnread();
                if (current() && count != null) _setCount(count);
              }
            } catch (_) {
              // Neither a read failure nor a stale session changes the
              // result of the original write.
            }
          }
        }
      });
      return succeeded && generation == _generation && !_closed;
    } finally {
      if (generation == _generation && !_closed) clearing.value = false;
    }
  }

  Future<void> _read(String id, Future<void> Function(bool Function()) action) {
    final existing = _reads[id];
    if (existing != null) return existing;
    final work = _enqueue(action);
    _reads[id] = work;
    return work.whenComplete(() {
      if (identical(_reads[id], work)) _reads.remove(id);
    });
  }

  Future<void> _enqueue(Future<void> Function(bool Function()) action) {
    final generation = _generation;
    bool current() =>
        !_closed && _generation == generation && _session == sessionKey();
    final work = _tail.then((_) async {
      if (current()) await action(current);
    });
    _tail = work.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return work;
  }

  Future<void> _load(bool full, bool Function() current) async {
    final page = await fetch(full ? 20 : 1);
    if (!current()) return;
    if (full) items.assignAll(page.items);
    final count = page.unreadCount;
    if (count != null) _setCount(count);
  }

  void _setCount(int count) {
    final next = count < 0 ? 0 : count;
    if (!_hasUnreadCount || unread.value != next) {
      unread.value = next;
      _hasUnreadCount = true;
      onCount?.call(next);
    }
  }
}
