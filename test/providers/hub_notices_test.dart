import 'dart:ui' show AppLifecycleState;

import 'package:codecore/l10n/l10n_for.dart';
import 'package:codecore/providers/hub_notices.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:codecore/services/notifications/desktop_notifier.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:codecore/services/share/share_notifier.dart';
import 'package:flutter_test/flutter_test.dart';

class _Platform extends NoopShareNotifier {
  bool foreground = false;
  final log = <String>[];
  final alerts = <bool>[];

  @override
  Future<bool> isForeground() async => foreground;
  @override
  Future<void> showOffer({
    required String offerId,
    required String title,
    required String body,
    required String accept,
    required String decline,
  }) async => log.add('offer $offerId');
  @override
  Future<void> clearOffer(String offerId) async => log.add('clearOffer $offerId');
  @override
  Future<void> showJamRequests({
    String? requestId,
    required String title,
    required String body,
    required String accept,
    required String decline,
    required String open,
    required Duration timeout,
    bool alert = true,
  }) async {
    alerts.add(alert);
    log.add('jam ${requestId ?? '-'} $title');
  }
  @override
  Future<void> clearJamRequests() async => log.add('clearJam');
}

class _Desktop implements DesktopNotifier {
  final shown = <(String, String)>[];
  @override
  Future<void> show({required String title, required String body}) async => shown.add((title, body));
}

void main() {
  final l = l10nFor('it');
  late _Platform platform;
  late JamHost host;
  JamHost? current; // a restarted hub's Jam
  late OfferService service;
  late HubNotices notices;
  late List<(String, bool)> answered;
  late int opened;
  _Desktop? desktop;
  late bool stuck; // the accept does not take effect (Jam full, another one starting)
  var now = DateTime(2026, 6, 1, 12);

  setUp(() {
    now = DateTime(2026, 6, 1, 12);
    platform = _Platform();
    current = null;
    desktop = null;
    stuck = false;
    answered = [];
    opened = 0;
    service = OfferService(deviceId: 'me', deviceName: 'Me');
  });

  /// Created inside the test body, so that the request timers are fake ones.
  void start() {
    host = JamHost(deviceId: 'me', deviceName: 'Me', now: () => now);
    notices = HubNotices(
      platform: () => platform,
      l10n: () => l,
      desktop: () => desktop,
      jam: () => current ?? host,
      service: () => service,
      onJamAction: () => (r, accept) {
        answered.add((r.fromId, accept));
        if (stuck) return;
        accept ? host.accept(r.id) : host.decline(r.id);
      },
      openRequests: () => opened++,
      acceptOffer: (_) {},
      declineOffer: (_) {},
    );
    host.onRequest = notices.surfaceJamRequest;
  }

  Future<JamRequest> ask(WidgetTester tester, String id, {bool remote = false}) async {
    final r = host
        .admitRequest(id: id, name: id, remote: remote, port: remote ? null : 4000, token: remote ? null : 'reqtoken-123')
        .request!;
    await tester.pump();
    return r;
  }

  testWidgets('1, 2, 1, 0 requests keep one notification in step', (tester) async {
    start();
    final a = await ask(tester, 'Anna');
    final b = await ask(tester, 'Bea');
    host.decline(a.id);
    await tester.pump();
    host.decline(b.id);
    await tester.pump();
    expect(platform.log, [
      'jam ${a.id} ${l.jamIncomingTitle('Anna')}',
      'jam - ${l.jamRequestsToStart(2)}', // no Jam yet
      'jam ${b.id} ${l.jamIncomingTitle('Bea')}',
      'clearJam',
    ]);
    host.dispose();
  });

  testWidgets('an expired request clears the notification and its buttons do nothing', (tester) async {
    start();
    final a = await ask(tester, 'Anna', remote: true);
    now = now.add(jamRemoteRequestTtl);
    await tester.pump(jamRemoteRequestTtl);
    expect(platform.log.last, 'clearJam');
    notices.onAction(a.id, true);
    expect(answered, isEmpty);
    host.dispose();
  });

  testWidgets('a button answers its own request; a second one that arrived meanwhile is shown', (tester) async {
    start();
    final a = await ask(tester, 'Anna');
    final b = await ask(tester, 'Bea');
    platform.log.clear();
    notices.onAction(a.id, true); // tapped just before the summary replaced it
    await tester.pump();
    expect(answered, [('Anna', true)]);
    expect(platform.log.last, 'jam ${b.id} ${l.jamNoticeJoinTitle('Bea')}');
    host.dispose();
  });

  testWidgets('an accept that does not take effect posts the notification again', (tester) async {
    start();
    stuck = true;
    final a = await ask(tester, 'Anna');
    platform.log.clear();
    notices.onAction(a.id, true);
    await tester.pump();
    expect(platform.log, ['clearJam', 'jam ${a.id} ${l.jamIncomingTitle('Anna')}']);
    host.dispose();
  });

  testWidgets('a button of a request already gone clears the notification', (tester) async {
    start();
    await ask(tester, 'Anna');
    current = JamHost(deviceId: 'me', deviceName: 'Me'); // the hub restarted
    platform.log.clear();
    notices.onAction('gone', true);
    expect(platform.log, ['clearJam']);
    current!.dispose();
    host.dispose();
  });

  testWidgets('leaving the app with a request unanswered posts it; coming straight back clears it', (tester) async {
    start();
    notices.onPause();
    expect(platform.log, isEmpty);
    platform.foreground = true;
    final a = await ask(tester, 'Anna');
    platform.foreground = false;
    notices.onPause();
    notices.onResume();
    expect(platform.log, ['jam ${a.id} ${l.jamIncomingTitle('Anna')}', 'clearJam']);
    platform.log.clear();
    notices.onPause(); // leaving again after having come back
    host.decline(a.id);
    await tester.pump();
    expect(platform.log, ['jam ${a.id} ${l.jamIncomingTitle('Anna')}', 'clearJam']);
    host.dispose();
  });

  testWidgets('to a guest of a Jam the request is to join it', (tester) async {
    start();
    host.attachGuest('sid', 'filetoken', () => null);
    final a = await ask(tester, 'Anna');
    expect(platform.log, ['jam ${a.id} ${l.jamNoticeJoinTitle('Anna')}']);
    host.dispose();
  });

  testWidgets('in front: no notification; coming back opens the sheet once and clears it', (tester) async {
    start();
    platform.foreground = true;
    final a = await ask(tester, 'Anna');
    expect(platform.log, isEmpty);
    notices.onResume();
    expect(opened, 1);
    expect(platform.log, ['clearJam']);
    host.decline(a.id);
    notices.onResume();
    expect(opened, 1);
    host.dispose();
  });

  testWidgets('a friend let in alone leaves no notification', (tester) async {
    start();
    host.onAutoAccept = (r) => host.accept(r.id);
    host.admitRequest(id: 'f', name: 'F', port: 4000, token: 'reqtoken-123', friend: true, autoAccept: true);
    await tester.pump();
    expect(platform.log, isEmpty);
    host.dispose();
  });

  testWidgets('a file offer keeps its own notification next to the Jam one', (tester) async {
    start();
    final o = IncomingOffer(
        offerId: 'o1', fromId: 'f', fromName: 'n', fromHost: '10.0.0.2', fromPort: 1, token: 'tok12345', items: []);
    service.incoming[o.offerId] = o;
    await notices.surfaceIncoming(o);
    final a = await ask(tester, 'Anna');
    host.decline(a.id);
    await tester.pump();
    notices.clearStale();
    expect(platform.log, ['offer o1', 'jam ${a.id} ${l.jamIncomingTitle('Anna')}', 'clearJam']);
    service.incoming.remove('o1');
    notices.clearStale();
    expect(platform.log.last, 'clearOffer o1');
    host.dispose();
  });

  testWidgets('computer: a notice with the count only when the window is not in front', (tester) async {
    start();
    platform.foreground = true; // the desktop platform has no background
    final notice = desktop = _Desktop();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await ask(tester, 'Anna');
    await ask(tester, 'Bea');
    expect(notice.shown, [
      (l.jamRequestsToStart(1), l.jamIncomingTitle('Anna')),
      (l.jamRequestsToStart(2), l.jamIncomingTitle('Bea')),
    ]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await ask(tester, 'Cora');
    expect(notice.shown, hasLength(2));
    host.dispose();
  });

  testWidgets('a new request alerts, a change of the count does not', (tester) async {
    start();
    final a = await ask(tester, 'Anna');
    await ask(tester, 'Bea');
    host.decline(a.id);
    await tester.pump();
    expect(platform.alerts, [true, true, false]);
    host.dispose();
  });

  testWidgets('a stopped hub clears the Jam notification', (tester) async {
    start();
    await ask(tester, 'Anna');
    platform.log.clear();
    host.dispose();
    await tester.pump();
    expect(platform.log, ['clearJam']);
  });

  testWidgets('after a hub restart the notification follows the new Jam', (tester) async {
    start();
    final a = await ask(tester, 'Anna');
    host.decline(a.id);
    await tester.pump();
    final next = current = JamHost(deviceId: 'me', deviceName: 'Me', now: () => now)
      ..onRequest = notices.surfaceJamRequest;
    final b = next.admitRequest(id: 'Bea', name: 'Bea', port: 4000, token: 'reqtoken-123').request!;
    await tester.pump();
    platform.log.clear();
    next.decline(b.id);
    await tester.pump();
    expect(platform.log, ['clearJam']);
    next.dispose();
    host.dispose();
  });

  testWidgets('with the app in front a change in the list posts nothing', (tester) async {
    start();
    platform.foreground = true;
    final a = await ask(tester, 'Anna');
    await ask(tester, 'Bea');
    host.decline(a.id);
    await tester.pump();
    expect(platform.log, isEmpty);
    host.dispose();
  });
}
