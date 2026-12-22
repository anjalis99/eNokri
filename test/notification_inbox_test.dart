import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/shared/notification_inbox.dart';

typedef _Item = ({String id, bool read});

class _InboxFixture {
  String? session = 'user:first';
  int? total = 8;
  bool writeFails = false;
  int reads = 0;
  int fetches = 0;
  var rows = <_Item>[(id: '1', read: false), (id: '2', read: false)];
  Future<NotificationPage<_Item>>? pendingFetch;
  final published = <int>[];

  late final inbox = NotificationInbox<_Item>(
    sessionKey: () => session,
    fetch: (_) async {
      fetches++;
      final pending = pendingFetch;
      if (pending != null) return pending;
      return (items: List<_Item>.of(rows), unreadCount: total);
    },
    idOf: (item) => item.id,
    isRead: (item) => item.read,
    asRead: (item) => (id: item.id, read: true),
    readOnServer: (id) async {
      reads++;
      if (writeFails) throw StateError('write failed');
      rows = [
        for (final item in rows)
          if (item.id == id) (id: id, read: true) else item,
      ];
      if (total != null && total! > 0) total = total! - 1;
    },
    readAllOnServer: () async {
      if (writeFails) throw StateError('write failed');
      rows = [for (final item in rows) (id: item.id, read: true)];
      total = 0;
    },
    onCount: published.add,
  );
}

NotificationPage<_Item> _parse(Map<String, dynamic> response, {int perPage = 20}) =>
    parseNotificationPage(
      response,
      perPage: perPage,
      fromJson: (row) => (
        id: row['id'].toString(),
        read: notificationFlag(row['is_read']) ?? false,
      ),
      isRead: (item) => item.read,
    );

void main() {
  test('global unread count is authoritative including zero and string values', () {
    final response = {
      'data': {
        'unread_count': '0',
        'notifications': {
          'items': [
            {'id': 1, 'is_read': '0'},
            {'id': '1', 'is_read': 0},
            {'id': 2, 'is_read': '1'},
          ],
        },
      },
    };
    final page = _parse(response);
    expect(page.unreadCount, 0);
    expect(page.items, [(id: '1', read: false), (id: '2', read: true)]);
    expect(notificationUnreadCount({'unread_count': -2}), 0);
    expect(notificationUnreadCount({'unread_count': double.nan}), isNull);
  });

  test('a partial page does not fabricate a global total', () {
    final response = {
      'data': {
        'items': [
          {'id': 1, 'is_read': 0},
        ],
        'pagination': {'has_more': true},
      },
    };
    expect(_parse(response, perPage: 1).unreadCount, isNull);
    (response['data']!['pagination'] as Map)['has_more'] = false;
    expect(_parse(response, perPage: 1).unreadCount, 1);
  });

  test('reads nested paginator data and rejects a later page as a total', () {
    final response = {
      'data': {
        'notifications': {
          'data': [
            {'id': 3, 'is_read': false},
          ],
          'current_page': 2,
          'last_page': 2,
        },
      },
    };
    final page = _parse(response);
    expect(page.items, [(id: '3', read: false)]);
    expect(page.unreadCount, isNull);
  });

  test('accepts a direct notification list', () {
    final page = _parse({
      'data': [
        {'id': 1, 'is_read': false},
        {'id': 2, 'is_read': true},
      ],
    });
    expect(page.items, hasLength(2));
    expect(page.unreadCount, 1);
  });

  test('concurrent refresh calls share a request and a push sync reads the server total', () async {
    final fixture = _InboxFixture();
    await Future.wait(List.generate(4, (_) => fixture.inbox.refresh()));
    expect(fixture.fetches, 1);
    expect(fixture.inbox.unread.value, 8);

    fixture.total = 10;
    await fixture.inbox.refresh();
    await fixture.inbox.refresh();
    expect(fixture.inbox.unread.value, 10);
    expect(fixture.published, [8, 10]);
  });

  test('reading one item preserves unread rows outside the loaded page', () async {
    final fixture = _InboxFixture();
    await fixture.inbox.refresh(full: true);
    await Future.wait([
      fixture.inbox.markRead('1'),
      fixture.inbox.markRead('1'),
    ]);
    expect(fixture.reads, 1);
    expect(fixture.inbox.unread.value, 7);
    expect(fixture.inbox.items.first.read, isTrue);
    expect(fixture.inbox.items.last.read, isFalse);
    await fixture.inbox.markAllAndRefresh();
    expect(fixture.inbox.unread.value, 0);
    expect(fixture.inbox.items.every((item) => item.read), isTrue);
  });

  test('a failed mark-read or mark-all leaves server state visible', () async {
    final fixture = _InboxFixture()..writeFails = true;
    await fixture.inbox.refresh(full: true);
    await expectLater(fixture.inbox.markRead('1'), throwsStateError);
    await expectLater(fixture.inbox.markAllAndRefresh(), throwsStateError);
    expect(fixture.inbox.unread.value, 8);
    expect(fixture.inbox.items.every((item) => !item.read), isTrue);
  });

  test('an earlier refresh cannot restore the pre-read count', () async {
    final fixture = _InboxFixture();
    await fixture.inbox.refresh(full: true);
    final response = Completer<NotificationPage<_Item>>();
    fixture.pendingFetch = response.future;
    final loading = fixture.inbox.refresh();
    final marking = fixture.inbox.markRead('1');
    response.complete((items: fixture.rows, unreadCount: 8));
    await Future.wait([loading, marking]);
    expect(fixture.inbox.unread.value, 7);
  });

  test('logout and login discard in-flight rows from the previous account', () async {
    final fixture = _InboxFixture();
    await fixture.inbox.refresh(full: true);
    final oldResponse = Completer<NotificationPage<_Item>>();
    fixture.pendingFetch = oldResponse.future;
    final loadingOld = fixture.inbox.refresh(full: true);
    await Future<void>.delayed(Duration.zero);

    fixture.session = null;
    fixture.inbox.syncSession();
    expect(fixture.inbox.items, isEmpty);
    expect(fixture.inbox.unread.value, 0);

    fixture.session = 'employer:second';
    fixture.pendingFetch = null;
    fixture.rows = [(id: '50', read: false)];
    fixture.total = 1;
    await fixture.inbox.refresh(full: true);
    oldResponse.complete((items: [(id: '1', read: false)], unreadCount: 9));
    await loadingOld;
    expect(fixture.inbox.items.single.id, '50');
    expect(fixture.inbox.unread.value, 1);

    final reopened = _InboxFixture()..total = fixture.total;
    await reopened.inbox.refresh();
    expect(reopened.inbox.unread.value, 1);
  });

  test('clear waits for the server and keeps new arrivals and their count', () async {
    final fixture = _InboxFixture();
    await fixture.inbox.refresh(full: true);
    final response = Completer<int>();
    var writes = 0;
    Future<bool> clear() => fixture.inbox.clearAll(
      write: () {
        writes++;
        return response.future;
      },
      fetchUnread: () async => 3,
    );
    final first = clear();
    expect(await clear(), isFalse);
    expect(fixture.inbox.items.length, 2);
    expect(fixture.inbox.unread.value, 8);
    fixture.rows = [(id: 'new', read: false)];
    fixture.total = 2;
    response.complete(1);
    expect(await first, isTrue);
    expect(writes, 1);
    expect(fixture.inbox.items.single.id, 'new');
    expect(fixture.inbox.unread.value, 3);
    expect(fixture.published, containsAllInOrder([8, 1, 2, 3]));
  });

  test('clear failure refetches before releasing the lock', () async {
    final fixture = _InboxFixture();
    await fixture.inbox.refresh(full: true);
    final pending = Completer<NotificationPage<_Item>>();
    fixture.pendingFetch = pending.future;
    final before = fixture.inbox.items.toList();
    final clear = fixture.inbox.clearAll(
      write: () async => throw TimeoutException('fixture'),
      fetchUnread: () async => null,
    );
    final error = expectLater(clear, throwsA(isA<TimeoutException>()));
    expect(fixture.inbox.clearing.value, isTrue);
    expect(fixture.inbox.items, before);
    await Future<void>.delayed(Duration.zero);
    pending.completeError(StateError('offline'));
    await error;
    expect(fixture.inbox.clearing.value, isFalse);
    expect(fixture.inbox.items, before);
    expect(fixture.inbox.unread.value, 8);
  });

  test('an old clear response cannot affect the replacement account', () async {
    final fixture = _InboxFixture();
    await fixture.inbox.refresh(full: true);
    final pending = Completer<int>();
    final started = Completer<void>();
    final clear = fixture.inbox.clearAll(
      write: () {
        started.complete();
        return pending.future;
      },
      fetchUnread: () async => 0,
    );
    await started.future;
    fixture.session = 'employer:second';
    fixture.rows = [(id: 'other', read: false)];
    fixture.total = 1;
    await fixture.inbox.refresh(full: true);
    pending.complete(0);
    expect(await clear, isFalse);
    expect(fixture.inbox.items.single.id, 'other');
    expect(fixture.inbox.unread.value, 1);
  });

  test('empty inbox can be cleared repeatedly', () async {
    final fixture = _InboxFixture()..rows = [];
    fixture.total = 0;
    for (var attempt = 0; attempt < 2; attempt++) {
      expect(await fixture.inbox.clearAll(
        write: () async => 0,
        fetchUnread: () async => 0,
      ), isTrue);
    }
    expect(fixture.inbox.items, isEmpty);
    expect(fixture.inbox.unread.value, 0);
  });

  test('notification action data accepts FCM JSON and rejects malformed input', () {
    expect(decodeNotificationActionData('{"application_id":12}'), {'application_id': 12});
    expect(decodeNotificationActionData('not JSON'), isEmpty);
  });

  test('foreground deliveries deduplicate notification and FCM IDs per account', () {
    final window = NotificationDeliveryWindow();
    expect(window.accept('user', notificationId: '1', messageId: 'm1'), isTrue);
    expect(window.accept('user', notificationId: '1', messageId: 'm2'), isFalse);
    expect(window.accept('user', messageId: 'm1'), isFalse);
    expect(window.accept('user', notificationId: '2', messageId: 'm3'), isTrue);
    expect(window.accept('employer', notificationId: '1', messageId: 'm1'), isTrue);
    window.clear();
    expect(window.accept('employer', notificationId: '1', messageId: 'm1'), isTrue);
  });
}
