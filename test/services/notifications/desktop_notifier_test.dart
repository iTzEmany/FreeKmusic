import 'dart:async';

import 'package:codecore/l10n/app_localizations_it.dart';
import 'package:codecore/services/notifications/desktop_hooks.dart';
import 'package:codecore/services/notifications/desktop_notifier.dart';
import 'package:dbus/dbus.dart';
// ignore: depend_on_referenced_packages -- ships with flutter_test
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../releases/release_notification_text_test.dart' show fresh;

class _Fake implements DesktopNotifier {
  final shown = <(String, String)>[];
  @override
  Future<void> show({required String title, required String body}) async => shown.add((title, body));
}

class _FakeClient extends Fake implements DBusClient {
  Map<String, Object?>? call;
  Object? error;
  bool hang = false;
  @override
  Future<DBusMethodSuccessResponse> callMethod({
    String? destination,
    required DBusObjectPath path,
    String? interface,
    required String name,
    Iterable<DBusValue> values = const [],
    DBusSignature? replySignature,
    bool noReplyExpected = false,
    bool noAutoStart = false,
    bool allowInteractiveAuthorization = false,
  }) async {
    if (hang) return Completer<DBusMethodSuccessResponse>().future;
    if (error != null) throw error!;
    call = {'dest': destination, 'path': path.value, 'iface': interface, 'name': name, 'values': values.toList()};
    return DBusMethodSuccessResponse([const DBusUint32(1)]);
  }
}

void main() {
  test('Linux: Notify on org.freedesktop.Notifications with title and body', () async {
    final c = _FakeClient();
    await DbusNotifier(client: c).show(title: 'Nuove uscite', body: 'Una cosa');
    expect(c.call!['dest'], 'org.freedesktop.Notifications');
    expect(c.call!['path'], '/org/freedesktop/Notifications');
    expect(c.call!['iface'], 'org.freedesktop.Notifications');
    expect(c.call!['name'], 'Notify');
    final v = c.call!['values']! as List<DBusValue>;
    expect(v.map((e) => e.signature.value).join(), 'susssasa{sv}i');
    expect((v[3] as DBusString).value, 'Nuove uscite');
    expect((v[4] as DBusString).value, 'Una cosa');
  });

  test('Linux: markup in the title or body arrives escaped', () async {
    final c = _FakeClient();
    await DbusNotifier(client: c).show(title: 'Tom & Jerry', body: '<a href=x>click</a>');
    final v = c.call!['values']! as List<DBusValue>;
    expect((v[3] as DBusString).value, 'Tom &amp; Jerry');
    expect((v[4] as DBusString).value, '&lt;a href=x&gt;click&lt;/a&gt;');
  });

  test('Linux: a daemon that never answers is given up after a few seconds', () {
    fakeAsync((t) {
      final c = _FakeClient()..hang = true;
      var done = false;
      DbusNotifier(client: c).show(title: 't', body: 'b').then((_) => done = true);
      t.elapse(const Duration(seconds: 6));
      expect(done, isTrue);
    });
  });

  test('Linux: no daemon on the bus is logged, not thrown', () async {
    final c = _FakeClient()..error = DBusServiceUnknownException(DBusMethodErrorResponse('org.freedesktop.DBus.Error.ServiceUnknown'));
    await DbusNotifier(client: c).show(title: 't', body: 'b');
  });

  test('release hook words the notice like Android', () async {
    final n = _Fake();
    await desktopReleaseHook(n, () => 'it')([fresh('Lucio Corsi', 'Volevo essere un duro')]);
    expect(n.shown, [('Nuove uscite', 'Nuova uscita: Volevo essere un duro di Lucio Corsi')]);
  });

  test('release hook says nothing when every artist is muted', () async {
    final n = _Fake();
    await desktopReleaseHook(n, () => 'it')([fresh('A', 'x', muted: true)]);
    expect(n.shown, isEmpty);
  });

  test('new episodes: counted, and silent at zero', () async {
    final n = _Fake();
    final l = AppLocalizationsIt();
    await notifyNewEpisodes(n, l, 0);
    await notifyNewEpisodes(n, l, 3);
    expect(n.shown, [('Nuovi episodi', '3 nuovi episodi')]);
  });
}
