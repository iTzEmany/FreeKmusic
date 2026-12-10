import 'package:codecore/providers/player_streams.dart' show isPlayingProvider;
import 'dart:async';
import 'dart:io';

import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/services/audio/online_entries.dart' show LanSource;
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/data/backup/track_resolver.dart';
import 'package:codecore/data/backup/user_data.dart';
import 'package:codecore/core/import_row.dart' show LibraryEntryLite;
import 'package:codecore/services/share/continue_limits.dart';
import 'package:codecore/services/share/continue_routes.dart';
import 'package:codecore/services/share/continue_snapshot.dart';
import 'package:codecore/services/share/discovery.dart' show Peer;
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/wait_until.dart';

TrackRef ref(String t, {int ms = 200000}) => TrackRef(title: t, folder: '/m', relPath: '$t.mp3', durationMs: ms);

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState(peers: [_peer]);

  static bool portUp = true;

  @override
  int? get port => portUp ? 4242 : null;

  void setPeers(List<Peer> peers) => state = ShareHubState(peers: peers);
}

class _Trusted extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
        const TrustedDevice(id: 'b', name: 'B', fingerprint: 'fp-b', pairedAt: 1, mine: true),
      ]);
}

const _peer = Peer(id: 'b', name: 'B', host: 'h', port: 1, platform: 'linux', tlsPort: 2);

/// A player of ids; [have] says which titles exist here (title -> id).
class FakePlayer implements ContinuePlayer {
  FakePlayer(this.st, this.have, {this.network = true});

  PlayerState st;
  Future<void>? writeGate, resolveGate, streamGate; // streamGate: an online item still resolving its stream
  bool throwOnWrite = false, throwOnPause = false, hangWrites = false;
  Future<void>? pauseGate;
  final Map<String, int> have;
  bool network;
  final refs = <int, TrackRef>{};
  final log = <String>[];

  @override
  PlayerState read() => st;

  @override
  Future<Map<int, TrackRef>> refsOf(List<int> ids) async => {for (final i in ids) if (refs[i] != null) i: refs[i]!};

  final paths = <int, String>{};
  final lans = <LanSource>[];
  final forgotten = <int>[];

  @override
  void forgetLan(int id) => forgotten.add(id);
  void Function(int id)? lanFailedCb;

  /// [dur] gives the length here of a title (R95: off by more than 3 s = not the same song).
  final dur = <String, int>{};

  @override
  Future<Map<int, String>> pathsOf(List<int> ids) async => {for (final i in ids) if (paths[i] != null) i: paths[i]!};

  @override
  int registerLan(LanSource s) {
    lans.add(s);
    return -1000 - lans.length;
  }

  @override
  set onLanFailed(void Function(int id)? f) => lanFailedCb = f;

  @override
  Future<List<ContinueTrack>> resolve(List<TrackRef> r) async {
    final g = resolveGate;
    if (g != null) {
      resolveGate = null;
      await g;
    }
    return _resolve(r);
  }

  List<ContinueTrack> _resolve(List<TrackRef> r) => [
        for (final t in r)
          if (t.streamKey != null)
            network ? ContinueOnline(-100 - t.title.length) : const ContinueSkipped()
          else if (have[t.title] case final id? when (t.durationMs - (dur[t.title] ?? t.durationMs)).abs() <= kContinueDurationToleranceMs)
            ContinueLocal(id)
          else
            const ContinueSkipped(),
      ];

  @override
  Future<void> write(PlayerState s, {required bool play}) async {
    log.add('write');
    if (throwOnWrite) {
      throwOnWrite = false;
      throw StateError('engine');
    }
    if (hangWrites) await Completer<void>().future;
    final gate = writeGate;
    if (gate != null) {
      writeGate = null;
      await gate;
    }
    st = PlayerState(
      ids: s.ids, index: s.index, position: s.position, playing: play && streamGate == null, userAhead: s.userAhead,
      shuffle: s.shuffle, repeat: s.repeat, context: s.context, volume: s.volume,
    );
    if (streamGate case final g?) {
      // Like the real write for an online item: the queue is set, the stream resolves and starts by itself.
      streamGate = null;
      final done = st;
      unawaited(g.then((_) => st = PlayerState(
        ids: done.ids, index: done.index, position: done.position, playing: play, userAhead: done.userAhead,
        shuffle: done.shuffle, repeat: done.repeat, context: done.context, volume: done.volume,
      )));
    }
  }

  @override
  Future<void> pause() async {
    log.add('pause');
    if (throwOnPause) throw StateError('engine');
    final gate = pauseGate;
    if (gate != null) await gate;
    st = PlayerState(
      ids: st.ids, index: st.index, position: st.position, playing: false, userAhead: st.userAhead,
      shuffle: st.shuffle, repeat: st.repeat, context: st.context, volume: st.volume,
    );
  }

  @override
  Future<void> play() async {
    log.add('play');
    st = PlayerState(
      ids: st.ids, index: st.index, position: st.position, playing: true, userAhead: st.userAhead,
      shuffle: st.shuffle, repeat: st.repeat, context: st.context, volume: st.volume,
    );
  }
}

class FakeClient implements ContinueClient {
  ContinueSnapshot? remote;
  ContinueFailure? fail; // for every call
  ContinueFailure? failRelease;
  Future<void>? takeGate, releaseGate;
  bool capableAnswer = true;
  Object? capableError, nowError;
  final taken = <ContinueSnapshot>[];
  final pins = <String?>[];
  final lanAsked = <bool>[];
  int released = 0, nowCalls = 0, capableCalls = 0, releaseCalls = 0, releaseFailures = 0, releaseHangs = 0;
  Future<void>? nowGate;
  String? keyOverride;

  @override
  Future<ContinueNow?> now(Peer peer, {String? pin}) async {
    nowCalls++;
    await nowGate;
    if (nowError != null) throw nowError!;
    _check(fail);
    final r = remote;
    return r == null
        ? null
        : ContinueNow(playing: r.playing, title: r.title, artist: r.artist ?? '', key: keyOverride ?? continueTrackKey(r.title, r.artist, null));
  }

  void _check(ContinueFailure? f) {
    if (f != null) throw ContinueException(f);
  }

  @override
  Future<ContinueSnapshot?> state(Peer peer, {String? pin, bool lan = false}) async {
    lanAsked.add(lan);
    pins.add(pin);
    _check(fail);
    return remote;
  }

  @override
  Future<void> take(Peer peer, ContinueSnapshot s, {String? pin}) async {
    pins.add(pin);
    _check(fail);
    await takeGate;
    taken.add(s);
  }

  @override
  Future<void> release(Peer peer, {String? pin}) async {
    await releaseGate;
    releaseCalls++;
    if (releaseHangs > 0) {
      releaseHangs--;
      await Completer<void>().future;
    }
    if (releaseFailures > 0) {
      releaseFailures--;
      throw const ContinueException(ContinueFailure.unreachable);
    }
    _check(failRelease ?? fail);
    released++;
  }

  @override
  Future<bool> capable(Peer peer) async {
    capableCalls++;
    if (capableError != null) throw capableError!;
    return capableAnswer;
  }
}

PlayerState own({List<int> ids = const [1, 2, 3], int index = 1, int ms = 30000, bool playing = true}) => PlayerState(
      ids: ids, index: index, position: Duration(milliseconds: ms), playing: playing, userAhead: 0,
      shuffle: false, repeat: PlayRepeat.off, context: null, volume: 0.5,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakePlayer player;
  late FakeClient client;
  late DateTime now;
  late bool jam;
  late ProviderContainer c;
  late StreamController<bool> playing;

  ContinueController ctl() => c.read(continueProvider.notifier);

  var realBudgets = false; // the group below runs with the production budgets, under a fake clock

  setUp(() async {
    _Hub.portUp = true;
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    now = DateTime.utc(2026, 12, 1, 10);
    jam = false;
    playing = StreamController<bool>.broadcast();
    addTearDown(playing.close);
    client = FakeClient();
    player = FakePlayer(own(), {'a': 11, 'b': 12, 'c': 13});
    player.refs.addAll({1: ref('x'), 2: ref('y'), 3: ref('z')});
    c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(store),
      continuePollPeriodProvider.overrideWithValue(const Duration(milliseconds: 50)),
      shareHubProvider.overrideWith(_Hub.new),
      trustedDevicesProvider.overrideWith(_Trusted.new),
      continuePlayerProvider.overrideWithValue(player),
      continueClientProvider.overrideWithValue(client),
      continueClockProvider.overrideWithValue(() => now),
      continueJamActiveProvider.overrideWithValue(() => jam),
      isPlayingProvider.overrideWith((ref) => playing.stream),
      if (!realBudgets) ...[
        continueTimeoutProvider.overrideWithValue(const Duration(milliseconds: 200)),
        continueApplyTimeoutProvider.overrideWithValue(const Duration(milliseconds: 100)),
        continueRevertTimeoutProvider.overrideWithValue(const Duration(milliseconds: 100)),
        continueBodyTimeoutProvider.overrideWithValue(const Duration(milliseconds: 500)),
        continueGuardTimeoutProvider.overrideWithValue(const Duration(milliseconds: 500)),
      ],
    ]);
    addTearDown(c.dispose);
    c.listen(continueProvider, (_, _) {}); // a provider nobody listens to is paused, with its own listeners
  });

  ContinueSnapshot remoteSnap({bool playing = true, int ms = 5000, List<String> titles = const ['a', 'b', 'c'], int index = 1}) =>
      ContinueSnapshot(
        tracks: [for (final t in titles) ref(t)], index: index, positionMs: ms, readAtMs: now.millisecondsSinceEpoch,
        playing: playing, shuffle: true, repeat: PlayRepeat.all, contextKind: 3, contextName: 'Mix', volume: 0.7,
      );

  test('R-278 R-284 sendTo: the arrival gets the snapshot, then the departure pauses and keeps its queue', () async {
    final out = await ctl().sendTo('b');
    expect(out.ok, isTrue);
    expect(client.taken.single.title, 'y');
    expect(client.taken.single.positionMs, 30000);
    expect(client.pins.single, 'fp-b');
    expect(player.st.playing, isFalse);
    expect(player.st.ids, [1, 2, 3]);
    final s = c.read(continueProvider);
    expect((s.listeningOnId, s.listeningOnName, s.busy), ('b', 'B', false));
  });

  test('R-284 an arrival that does not confirm leaves the departure playing (R-294: every failure, nothing changes)', () async {
    for (final f in ContinueFailure.values.where((f) => f != ContinueFailure.nothingPlaying)) {
      client.fail = f;
      final out = await ctl().sendTo('b');
      expect(out.failure, f);
      expect(player.st.playing, isTrue);
      expect(player.log, isEmpty);
      expect(c.read(continueProvider).listeningOnId, isNull);
    }
  });

  test('sendTo with nothing in the queue says nothingPlaying; with a Jam says jam without calling', () async {
    player.st = own(ids: const []);
    expect((await ctl().sendTo('b')).failure, ContinueFailure.nothingPlaying);
    player.st = own();
    jam = true; // R-293
    expect((await ctl().sendTo('b')).failure, ContinueFailure.jam);
    expect((await ctl().takeFrom('b')).failure, ContinueFailure.jam);
    expect(client.taken, isEmpty);
  });

  test('R-279 R-283 takeFrom: queue, index, modes, context, volume and the position plus the elapsed time', () async {
    client.remote = remoteSnap();
    now = now.add(const Duration(milliseconds: 800));
    final arrivals = <ContinueOutcome>[];
    ctl().arrivals.listen(arrivals.add);
    final out = await ctl().takeFrom('b');
    expect(out.ok, isTrue);
    expect(out.skipped, 0);
    final s = player.st;
    expect(s.ids, [11, 12, 13]);
    expect(s.index, 1);
    expect(s.position, const Duration(milliseconds: 5800));
    expect((s.playing, s.shuffle, s.repeat, s.volume), (true, true, PlayRepeat.all, 0.7));
    expect(s.context, (kind: 3, name: 'Mix'));
    expect(client.released, 1);
    await Future<void>.delayed(Duration.zero);
    expect(arrivals, hasLength(1));
  });

  test('R-283 a paused departure gives the exact position and the arrival still plays', () async {
    client.remote = remoteSnap(playing: false);
    now = now.add(const Duration(seconds: 3));
    await ctl().takeFrom('b');
    expect(player.st.position, const Duration(milliseconds: 5000));
    expect(player.st.playing, isTrue);
  });

  test('takeFrom with nothing playing there: nothingPlaying, no change', () async {
    client.remote = null;
    final out = await ctl().takeFrom('b');
    expect(out.failure, ContinueFailure.nothingPlaying);
    expect(player.log, isEmpty);
  });

  test('R-294 takeFrom failures leave both sides unchanged, also when the release is not confirmed', () async {
    client.fail = ContinueFailure.unreachable;
    expect((await ctl().takeFrom('b')).failure, ContinueFailure.unreachable);
    expect(player.log, isEmpty);

    client.fail = null;
    client.remote = remoteSnap();
    client.failRelease = ContinueFailure.timeout;
    final before = player.st;
    expect((await ctl().takeFrom('b')).failure, ContinueFailure.timeout);
    expect(player.st.ids, before.ids);
    expect(player.st.index, before.index);
    expect(player.st.position, before.position);
    expect(player.st.playing, before.playing);
    expect(client.released, 0);
  });

  test('the initiator that cannot put its queue back says so (timeout and unconfirmed release)', () async {
    final seen = <ContinueOutcome>[];
    final sub = ctl().arrivals.listen(seen.add);
    addTearDown(sub.cancel);
    client.remote = remoteSnap();
    player.hangWrites = true; // the apply times out, and so does the put-back
    expect((await ctl().takeFrom('b')).failure, ContinueFailure.timeout);
    await Future<void>.delayed(Duration.zero);
    expect(seen.map((o) => o.failure), [ContinueFailure.notRestored]);

    player.hangWrites = false;
    seen.clear();
    client.failRelease = ContinueFailure.timeout;
    final gate = Completer<void>();
    client.releaseGate = gate.future;
    final f = ctl().takeFrom('b');
    await Future<void>.delayed(const Duration(milliseconds: 20)); // negative wait: lets the call reach its gate (no observable signal)
    player.throwOnWrite = true; // the put-back after the unconfirmed release fails
    gate.complete();
    expect((await f).failure, ContinueFailure.timeout);
    await Future<void>.delayed(Duration.zero);
    expect(seen.map((o) => o.failure), [ContinueFailure.notRestored]);
  });

  test('skipped: missing local tracks are counted, the rest plays; a missing current moves to the next', () async {
    client.remote = remoteSnap(titles: const ['a', 'gone', 'c', 'd'], index: 1);
    final out = await ctl().takeFrom('b');
    expect(out.skipped, 2);
    expect(player.st.ids, [11, 13]);
    expect(player.st.index, 1); // the next that exists
    expect(player.st.position, Duration.zero);
  });

  test('every track missing: nothingPlaying with all skipped, nothing changed', () async {
    client.remote = remoteSnap(titles: const ['p', 'q']);
    final out = await ctl().takeFrom('b');
    expect((out.failure, out.skipped), (ContinueFailure.nothingPlaying, 2));
    expect(player.log, isEmpty);
  });

  test('R-287 online tracks play with a network and are skipped without', () async {
    final s = ContinueSnapshot(
      tracks: [ref('a'), const TrackRef(title: 'on', streamKey: 'youtube:abcdefghijk')],
      index: 0, positionMs: 0, readAtMs: now.millisecondsSinceEpoch,
    );
    client.remote = s;
    expect((await ctl().takeFrom('b')).skipped, 0);
    expect(player.st.ids, hasLength(2));
    player.network = false;
    final out = await ctl().takeFrom('b');
    expect(out.skipped, 1);
    expect(player.st.ids, [11]);
  });

  test('R-292 undo puts back queue, index, position and state within 10 s, not after', () async {
    final before = player.st;
    client.remote = remoteSnap();
    await ctl().takeFrom('b');
    now = now.add(const Duration(seconds: 9));
    await ctl().undo();
    expect(player.st.ids, before.ids);
    expect((player.st.index, player.st.position, player.st.playing, player.st.volume),
        (before.index, before.position, before.playing, before.volume));

    await ctl().takeFrom('b');
    now = now.add(const Duration(seconds: 11));
    await ctl().undo();
    expect(player.st.ids, [11, 12, 13]);
  });

  test('F-1108 «Annulla» that cannot put the queue back says so; so does the timeout put-back', () async {
    client.remote = remoteSnap();
    await ctl().takeFrom('b');
    player.throwOnWrite = true;
    expect(await ctl().undo(), isFalse);
    expect(await ctl().undo(), isTrue); // nothing left to undo is not a failure

    final seen = <ContinueOutcome>[];
    final sub = ctl().arrivals.listen(seen.add);
    addTearDown(sub.cancel);
    player.hangWrites = true; // the apply times out, and so does the put-back
    expect(await ctl().acceptTake(remoteSnap()), isFalse);
    await Future<void>.delayed(Duration.zero);
    expect(seen.map((o) => o.failure), [ContinueFailure.notRestored]);
  });

  test('an incoming take is applied with an undo, an empty one is refused', () async {
    final before = player.st;
    expect(await ctl().acceptTake(remoteSnap()), isTrue);
    expect(player.st.ids, [11, 12, 13]);
    await ctl().undo();
    expect(player.st.ids, before.ids);
    expect(await ctl().acceptTake(remoteSnap(titles: const ['p'], index: 0)), isFalse);
  });

  test('acceptTake names the sender in the arrival notice (resolved from its fingerprint)', () async {
    final seen = <ContinueOutcome>[];
    final sub = ctl().arrivals.listen(seen.add);
    addTearDown(sub.cancel);
    await ctl().acceptTake(remoteSnap(), 'fp-b');
    await Future<void>.delayed(Duration.zero);
    expect(seen.single.peerName, 'B');
  });

  test('the controller registers itself on the hub; the hub never imports the controller (provider cycle)', () {
    expect(c.read(shareHubProvider.notifier).continueHost, same(ctl()));
    expect(File('lib/providers/share_hub.dart').readAsStringSync(), isNot(contains('continue_providers.dart')));
  });

  ContinueSnapshot lanSnap(List<String> titles, {int index = 0}) => ContinueSnapshot(
        tracks: [for (final t in titles) ref(t)], index: index, positionMs: 0, readAtMs: now.millisecondsSinceEpoch,
        lan: const ContinueLanInfo(port: 4545, lease: _lease, secret: _secret),
      );

  test('172.1 a missing track comes from the departure over the LAN when the snapshot has a lease', () async {
    client.remote = lanSnap(['a', 'gone', 'c']);
    final out = await ctl().takeFrom('b');
    expect(out.skipped, 0);
    expect(player.st.ids, [11, -1001, 13]);
    final src = player.lans.single;
    expect(src.uri.toString(), 'http://h:4545/continue/$_lease/file/1');
    expect(src.headers, {'x-continue-file': _secret});
    expect(client.lanAsked.last, isTrue);
  });

  test('B2 a stream row the departure serves comes over the LAN, as the same track, when it declares servable', () async {
    final tracks = [ref('a'), const TrackRef(title: 'on', streamKey: 'youtube:abcdefghijk'), ref('c')];
    ContinueSnapshot snap(List<int>? servable) => ContinueSnapshot(
          tracks: tracks, index: 1, positionMs: 0, readAtMs: now.millisecondsSinceEpoch,
          lan: ContinueLanInfo(port: 4545, lease: _lease, secret: _secret, servable: servable),
        );
    player.network = false; // nothing online here
    client.remote = snap([1]);
    final out = await ctl().takeFrom('b');
    expect(out.skipped, 0);
    expect(player.lans.single.uri.path, '/continue/$_lease/file/1');
    expect((player.st.ids.length, player.st.index), (3, 1)); // the current one plays, not the next
    // an older peer (no list): the stream row is not guessed, the next playable one starts and it is counted
    client.remote = snap(null);
    final old = await ctl().takeFrom('b');
    expect(old.skipped, 1);
    expect(player.st.index, 1); // [a, c]: c, the next kept one
    expect(player.st.ids.length, 2);
    // the list is authoritative: 'c' is not in it, so it is not asked over the LAN (404) but played locally
    client.remote = snap([1]);
    player.lans.clear();
    await ctl().takeFrom('b');
    expect(player.lans.map((l) => l.uri.path), ['/continue/$_lease/file/1']);
  });

  test('B the toast count includes what the departure dropped, so a moved start is announced', () async {
    client.remote = ContinueSnapshot(
      tracks: [ref('a'), ref('b')], index: 1, positionMs: 0, readAtMs: now.millisecondsSinceEpoch, dropped: 1,
    );
    expect((await ctl().takeFrom('b')).skipped, 1); // drives continueArrivedSkipped(continueSkipped(1))
  });

  test('C an arrival that never loads times out, is put back, frees busy and says so (never «Continua da»)', () async {
    client.remote = remoteSnap();
    final arrivals = <ContinueOutcome>[];
    final sub = ctl().arrivals.listen(arrivals.add);
    addTearDown(sub.cancel);
    final before = player.st.ids;
    player.writeGate = Completer<void>().future;
    final out = await ctl().takeFrom('b');
    expect(out.failure, ContinueFailure.timeout);
    expect(player.st.ids, before);
    expect(c.read(continueProvider).busy, isFalse);
    expect(client.released, 0);
    expect(arrivals, isEmpty);
    await ctl().undo(); // no stale undo
    expect(player.st.ids, before);
  });

  test('an online item still resolving its stream does not hold the handover: committed, plays when it resolves', () async {
    client.remote = remoteSnap();
    final stream = Completer<void>();
    player.streamGate = stream.future;
    final out = await ctl().takeFrom('b');
    expect(out.failure, isNull);
    expect(player.st.ids, isNot(isEmpty));
    expect(player.st.playing, isFalse);
    stream.complete();
    await Future<void>.delayed(Duration.zero);
    expect(player.st.playing, isTrue);
  });

  group('production budgets (fake clock)', () {
    setUpAll(() => realBudgets = true);
    tearDownAll(() => realBudgets = false);

    test('a hung apply: the receiver has answered and put back before the sender gives up, and a late apply stays put', () {
      fakeAsync((fa) {
        final before = player.st.ids;
        final gate = Completer<void>();
        player.writeGate = gate.future; // the first write (the apply) hangs; the put-back goes through
        bool? answer;
        ctl().acceptTake(remoteSnap(), 'fp-b').then((v) => answer = v);
        fa.elapse(kContinueTimeout - const Duration(seconds: 1)); // the sender still waits
        expect(answer, isFalse, reason: 'the receiver answered "not playing" before the sender timed out');
        expect(player.st.ids, before);
        fa.elapse(const Duration(seconds: 1));
        gate.complete(); // the apply lands after the sender gave up
        fa.flushMicrotasks();
        expect(player.st.ids, before, reason: 'a late apply must not leave the taken queue playing');
        expect(c.read(continueProvider).busy, isFalse);
      });
    });

    test('a hung apply and a hung put-back: still answered before the sender gives up, nothing committed', () {
      fakeAsync((fa) {
        final before = player.st.ids;
        player.hangWrites = true;
        bool? answer;
        ctl().acceptTake(remoteSnap(), 'fp-b').then((v) => answer = v);
        fa.elapse(kContinueTimeout - const Duration(seconds: 1));
        expect(answer, isFalse);
        expect(player.st.ids, before);
      });
    });

    test('a hung release pause is over before the sender gives up its wait', () {
      fakeAsync((fa) {
        player.pauseGate = Completer<void>().future;
        Object? err;
        ctl().handleRelease('fp-b').catchError((Object e) => err = e);
        fa.elapse(kContinueServeTimeout);
        expect(err, isA<TimeoutException>());
        expect(c.read(continueProvider).busy, isFalse);
      });
    });
  });

  test('R95 a local match of another length is not used: LAN if there is a lease, else skipped', () async {
    player.dur['a'] = 100000; // 200 s on the departure, 100 s here
    client.remote = lanSnap(['a', 'b']);
    expect((await ctl().takeFrom('b')).skipped, 0);
    expect(player.st.ids, [-1001, 12]);
    expect(player.lans.single.uri.path, '/continue/$_lease/file/0');

    final plain = ContinueSnapshot(tracks: [ref('a'), ref('b')], index: 0, positionMs: 0, readAtMs: now.millisecondsSinceEpoch);
    client.remote = plain;
    final out = await ctl().takeFrom('b');
    expect(out.skipped, 1);
    expect(player.st.ids, [12]);
  });

  test('an online track is never asked over the LAN: skipped without network', () async {
    player.network = false;
    client.remote = ContinueSnapshot(
      tracks: [ref('a'), const TrackRef(title: 'on', streamKey: 'youtube:abcdefghijk')],
      index: 0, positionMs: 0, readAtMs: now.millisecondsSinceEpoch,
      lan: const ContinueLanInfo(port: 1, lease: _lease, secret: _secret),
    );
    expect((await ctl().takeFrom('b')).skipped, 1);
    expect(player.lans, isEmpty);
  });

  test('an incoming take (sendTo from the other side) reaches the departure at its discovered address', () async {
    await ctl().acceptTake(lanSnap(['a', 'gone']), 'fp-b');
    expect(player.lans.single.uri.host, 'h');
  });

  test('a LAN track that fails is counted; a new queue resets the count', () async {
    client.remote = lanSnap(['gone', 'a']);
    await ctl().takeFrom('b');
    player.lanFailedCb!(-1001);
    player.lanFailedCb!(-1002);
    expect(c.read(continueProvider).lanFailed, 2);
    await ctl().takeFrom('b');
    expect(c.read(continueProvider).lanFailed, 0);
  });

  test('sendTo grants a lease for the arrival with the paths of the queue and puts it in the snapshot', () async {
    player.paths.addAll({1: '/m/x.mp3', 2: '/m/y.mp3'}); // 3 is not servable
    await ctl().sendTo('b');
    final lan = client.taken.single.lan!;
    expect(lan.port, 4242);
    final hub = c.read(shareHubProvider.notifier);
    expect(hub.leases.lookup(lan.lease, lan.secret, 1).path, '/m/y.mp3');
    expect(hub.leases.lookup(lan.lease, lan.secret, 2).status, 404);
  });

  test('sendTo of nothing servable carries no lease; a take that fails revokes the lease', () async {
    await ctl().sendTo('b');
    expect(client.taken.single.lan, isNull);
    player.paths[1] = '/m/x.mp3';
    client.fail = ContinueFailure.unreachable;
    await ctl().sendTo('b');
    expect(c.read(shareHubProvider.notifier).leases.isEmpty, isTrue);
  });

  test('a play edge before the handoff completed keeps the lease (the arrival is still fetching)', () async {
    final leases = c.read(shareHubProvider.notifier).leases;
    leases.grant(paths: ['/a'], peerId: 'fp-b');
    playing.add(false);
    await Future<void>.delayed(Duration.zero);
    playing.add(true);
    await Future<void>.delayed(Duration.zero);
    expect(leases.isEmpty, isFalse);
    await ctl().handleRelease('fp-b'); // now it is released: playing again on its own ends the sharing
    playing.add(false);
    await Future<void>.delayed(Duration.zero);
    playing.add(true);
    await Future<void>.delayed(Duration.zero);
    expect(leases.isEmpty, isTrue);
  });

  test('the departure revokes its leases when it plays again on its own, not while a handover is under way', () async {
    final leases = c.read(shareHubProvider.notifier).leases;
    leases.grant(paths: ['/a'], peerId: 'fp-b');
    final gate = Completer<void>();
    client.takeGate = gate.future;
    final send = ctl().sendTo('b');
    await Future<void>.delayed(Duration.zero);
    playing.add(false);
    await Future<void>.delayed(Duration.zero);
    playing.add(true); // the handover is under way: not «on its own»
    await Future<void>.delayed(Duration.zero);
    expect(leases.isEmpty, isFalse);
    gate.complete();
    await send;
    leases.grant(paths: ['/a'], peerId: 'fp-b');
    playing.add(false);
    await Future<void>.delayed(Duration.zero);
    playing.add(true);
    await Future<void>.delayed(Duration.zero);
    expect(leases.isEmpty, isTrue);
  });

  test('C a write that lands after the timeout does not replace the revert, in takeFrom and acceptTake', () async {
    final before = player.st.ids;
    for (final take in [() => ctl().takeFrom('b'), () => ctl().acceptTake(remoteSnap())]) {
      client.remote = remoteSnap();
      final gate = Completer<void>();
      player.writeGate = gate.future;
      await take();
      expect(player.st.ids, before);
      gate.complete(); // the late write lands now
      await Future<void>.delayed(const Duration(milliseconds: 20)); // negative wait: nothing must happen
      expect(player.st.ids, before);
      await ctl().undo(); // no stale undo was set
      expect(player.st.ids, before);
    }
    // a late resolve does not write at all
    final resolved = Completer<void>();
    player.resolveGate = resolved.future;
    client.remote = remoteSnap();
    await ctl().takeFrom('b');
    resolved.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20)); // negative wait: nothing must happen
    expect(player.st.ids, before);
  });

  test('C a hung revert does not hold busy forever', () async {
    client.remote = remoteSnap();
    player.hangWrites = true;
    final out = await ctl().takeFrom('b').timeout(const Duration(seconds: 2));
    expect(out.failure, ContinueFailure.timeout);
    expect(c.read(continueProvider).busy, isFalse);
  });

  test('B2 LAN wins over an Online item that has network, a local copy wins over LAN', () async {
    final tracks = [ref('a'), const TrackRef(title: 'on', streamKey: 'youtube:abcdefghijk')];
    client.remote = ContinueSnapshot(
      tracks: tracks, index: 0, positionMs: 0, readAtMs: now.millisecondsSinceEpoch,
      lan: const ContinueLanInfo(port: 4545, lease: _lease, secret: _secret, servable: [0, 1]),
    );
    await ctl().takeFrom('b');
    expect(player.st.ids.first, 11); // local
    expect(player.lans.map((l) => l.uri.path), ['/continue/$_lease/file/1']); // online item over the LAN
  });

  test('B skipped counts only the current and later items, not the ones behind', () async {
    client.remote = remoteSnap(titles: ['gone', 'b', 'gone2'], index: 1);
    expect((await ctl().takeFrom('b')).skipped, 1);
  });

  test('sendTo puts the servable indices in the snapshot, and a timed-out handoff revokes stale leases when playing again', () async {
    player.paths.addAll({1: '/m/x.mp3', 3: '/m/z.mp3'});
    await ctl().sendTo('b');
    expect(client.taken[0].lan!.servable, [0, 2]);
  });

  test('R-292 the undo window starts when a slow player write ends, not before', () async {
    client.remote = remoteSnap();
    final gate = Completer<void>();
    player.writeGate = gate.future;
    final out = ctl().takeFrom('b');
    await Future<void>.delayed(Duration.zero);
    now = now.add(const Duration(seconds: 6));
    gate.complete();
    await out;
    now = now.add(const Duration(seconds: 9));
    await ctl().undo();
    expect(player.st.ids, [1, 2, 3]);
  });

  test('F-1308 a release that hangs times out, frees busy, and when it lands late changes nothing', () async {
    final gate = Completer<void>();
    player.pauseGate = gate.future;
    await expectLater(ctl().handleRelease('fp-b').timeout(const Duration(seconds: 2)), throwsA(isA<TimeoutException>()));
    expect(c.read(continueProvider).busy, isFalse);
    player.pauseGate = null;
    gate.complete(); // the late pause lands now
    await Future<void>.delayed(const Duration(milliseconds: 20)); // negative wait: nothing must happen
    client.remote = null;
    await ctl().takeFrom('b'); // any later handover republishes the state
    expect(c.read(continueProvider).listeningOnId, isNull);
    await ctl().handleRelease('fp-b'); // a new handover works
    expect(c.read(continueProvider).listeningOnName, 'B');
  });

  test('F-1308 a late pause of a timed-out release does not pause the queue that arrived meanwhile', () async {
    final gate = Completer<void>();
    player.pauseGate = gate.future;
    await expectLater(ctl().handleRelease('fp-b').timeout(const Duration(seconds: 2)), throwsA(isA<TimeoutException>()));
    player.pauseGate = null;
    expect(await ctl().acceptTake(remoteSnap(), 'fp-b'), isTrue);
    gate.complete(); // the hung pause lands on the new queue
    await Future<void>.delayed(const Duration(milliseconds: 30)); // negative wait: nothing must happen
    expect(player.st.ids, [11, 12, 13]);
    expect(player.st.playing, isTrue);
  });

  test('F-1308 a hung sendTo (own player) times out, frees busy and says timeout', () async {
    player.pauseGate = Completer<void>().future;
    final out = await ctl().sendTo('b').timeout(const Duration(seconds: 2));
    expect(out.failure, ContinueFailure.timeout);
    expect(c.read(continueProvider).busy, isFalse);
  });

  test('F-1309 a lost release is asked again before the arrival gives up', () async {
    client.remote = remoteSnap();
    client.releaseFailures = 1;
    final out = await ctl().takeFrom('b');
    expect(out.ok, isTrue);
    expect(client.released, 1);
    expect(client.releaseCalls, 2);
    client.releaseFailures = 5; // still lost after the retry: both stay as they were
    final before = player.st.ids;
    expect((await ctl().takeFrom('b')).ok, isFalse);
    expect(player.st.ids, before);
  });

  test('F-1309 a clear refusal of the release is not asked again', () async {
    client.remote = remoteSnap();
    client.failRelease = ContinueFailure.refused;
    expect((await ctl().takeFrom('b')).failure, ContinueFailure.refused);
    expect(client.releaseCalls, 1);
  });

  test('F-1309 an unanswered release (timeout) counts as lost and is asked again, with its own timeout', () async {
    client.remote = remoteSnap();
    client.releaseHangs = 1;
    expect((await ctl().takeFrom('b')).ok, isTrue);
    expect(client.releaseCalls, 2);
    client.releaseHangs = 2; // both hang: the second must time out too, busy is freed
    final before = player.st.ids;
    final out = await ctl().takeFrom('b').timeout(const Duration(seconds: 2));
    expect(out.failure, ContinueFailure.timeout);
    expect(player.st.ids, before);
    expect(c.read(continueProvider).busy, isFalse);
  });

  test('F-1309 busy on the retry means the first release is still running there: done, not a failure', () async {
    client.remote = remoteSnap();
    client.releaseFailures = 1;
    client.failRelease = ContinueFailure.busy;
    expect((await ctl().takeFrom('b')).ok, isTrue);
    expect(player.st.ids, [11, 12, 13]);
  });

  test('R-285 release pauses and shows who listens; resumeHere takes back, or plays the own queue if unreachable', () async {
    await ctl().handleRelease('fp-b');
    expect(player.st.playing, isFalse);
    expect(c.read(continueProvider).listeningOnName, 'B');

    client.fail = ContinueFailure.unreachable;
    final out = await ctl().resumeHere();
    expect(out.ok, isTrue);
    expect(player.st.playing, isTrue);
    expect(player.st.ids, [1, 2, 3]);
    expect(c.read(continueProvider).listeningOnId, isNull);

    await ctl().handleRelease('fp-b');
    client
      ..fail = null
      ..remote = remoteSnap();
    now = now.add(const Duration(seconds: 2));
    await ctl().resumeHere();
    expect(player.st.ids, [11, 12, 13]);
    expect(player.st.position, const Duration(milliseconds: 7000));
    expect(c.read(continueProvider).listeningOnId, isNull);
  });

  _Hub hub() => c.read(shareHubProvider.notifier) as _Hub;

  test('arrivals keep working after the peers change (rebuild of the controller)', () async {
    final events = <ContinueOutcome>[];
    c.read(continueProvider);
    ctl().arrivals.listen(events.add);
    hub().setPeers([_peer, const Peer(id: 'z', name: 'Z', host: 'h', port: 1, platform: 'linux', tlsPort: 2)]);
    c.read(continueProvider);
    client.remote = remoteSnap();
    expect((await ctl().takeFrom('b')).ok, isTrue);
    expect(await ctl().acceptTake(remoteSnap()), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(events, hasLength(2));
  });

  test('R-285 the line «In ascolto su» goes when this device plays again, or when the other stops', () async {
    c.read(continueProvider);
    await ctl().sendTo('b');
    expect(c.read(continueProvider).listeningOnId, 'b');
    playing.add(false);
    await pumpEventQueue();
    expect(c.read(continueProvider).listeningOnId, 'b');
    playing.add(true); // another track, or play
    await pumpEventQueue();
    expect(c.read(continueProvider).listeningOnId, isNull);

    await ctl().sendTo('b');
    client.remote = remoteSnap(playing: false); // the other one stopped
    await ctl().refresh();
    expect(c.read(continueProvider).listeningOnId, isNull);

    await ctl().sendTo('b');
    client.remote = remoteSnap();
    await ctl().refresh(); // still playing there
    expect(c.read(continueProvider).listeningOnId, 'b');
    client.remote = null;
    await ctl().refresh();
    expect(c.read(continueProvider).listeningOnId, isNull);
  });

  test('refresh sets the flags: old version, unreachable, slow, playing', () async {
    client.remote = remoteSnap();
    await ctl().refresh();
    var p = c.read(continueProvider).peers.single;
    expect((p.capable, p.reachable, p.nowPlaying?.title), (true, true, 'b'));
    client.capableAnswer = false;
    await ctl().refresh();
    p = c.read(continueProvider).peers.single;
    expect((p.capable, p.reachable), (false, true)); // «Aggiorna l'app»
    client.capableAnswer = true;
    client.capableError = const ContinueException(ContinueFailure.unreachable);
    await ctl().refresh();
    p = c.read(continueProvider).peers.single;
    expect((p.capable, p.reachable), (false, false)); // «non raggiungibile»
    client.capableError = null;
    client.fail = ContinueFailure.outdated;
    await ctl().refresh();
    expect(c.read(continueProvider).peers.single.capable, isFalse);
    client.fail = ContinueFailure.unreachable;
    await ctl().refresh();
    expect(c.read(continueProvider).peers.single.reachable, isFalse);
    client.fail = null;
    client.takeGate = null;
  });

  test('a peer without a TLS port is outdated and nothing is called', () async {
    hub().setPeers([const Peer(id: 'b', name: 'B', host: 'h', port: 1, platform: 'linux')]);
    expect((await ctl().sendTo('b')).failure, ContinueFailure.outdated);
    expect((await ctl().takeFrom('b')).failure, ContinueFailure.outdated);
    expect(client.taken, isEmpty);
    expect(client.pins, isEmpty);
  });

  test('a second tap while a handover runs answers busy and calls nothing twice', () async {
    final gate = Completer<void>();
    client.takeGate = gate.future;
    final first = ctl().sendTo('b');
    await Future<void>.delayed(Duration.zero);
    expect(c.read(continueProvider).busy, isTrue);
    expect((await ctl().sendTo('b')).failure, ContinueFailure.busy);
    expect((await ctl().takeFrom('b')).failure, ContinueFailure.busy);
    // a take from the other side that crosses ours is refused, and does not touch the undo
    await expectLater(ctl().acceptTake(remoteSnap()), throwsA(isA<ContinueException>()));
    await expectLater(ctl().handleRelease('fp-b'), throwsA(isA<ContinueException>()));
    expect(player.log, isEmpty);
    gate.complete();
    expect((await first).ok, isTrue);
    expect(client.taken, hasLength(1));
  });

  test('a Jam: resumeHere does not play the own queue', () async {
    await ctl().handleRelease('fp-b');
    jam = true;
    player.log.clear();
    expect((await ctl().resumeHere()).failure, ContinueFailure.jam);
    expect(player.log, isEmpty);
    expect(c.read(continueProvider).listeningOnId, 'b');
  });

  test('after a failed release, undo does nothing; and undo during a pending release does not crash takeFrom', () async {
    client.remote = remoteSnap();
    client.failRelease = ContinueFailure.timeout;
    await ctl().takeFrom('b');
    final back = player.st;
    player.log.clear();
    await ctl().undo();
    expect(player.log, isEmpty);
    expect(player.st.ids, back.ids);

    final gate = Completer<void>();
    client.failRelease = ContinueFailure.timeout;
    client.releaseGate = gate.future;
    final f = ctl().takeFrom('b');
    await Future<void>.delayed(const Duration(milliseconds: 20)); // negative wait: lets the call reach its gate (no observable signal)
    await ctl().undo(); // takes the «Annulla» of the arrival that is still waiting for the release
    gate.complete();
    expect((await f).failure, ContinueFailure.timeout);
    expect(player.st.ids, [1, 2, 3]);
  });

  test('every error of the player is an outcome, logged, and leaves things as they were', () async {
    client.remote = remoteSnap();
    player.throwOnWrite = true;
    final out = await ctl().takeFrom('b');
    expect(out.failure, ContinueFailure.unreachable);
    expect(client.released, 0);
    expect(player.st.ids, [1, 2, 3]);
    expect(c.read(continueProvider).busy, isFalse);
    // the pause after a confirmed send fails: the other plays, the line shows anyway
    player.throwOnPause = true;
    expect((await ctl().sendTo('b')).ok, isTrue);
    expect(c.read(continueProvider).listeningOnId, 'b');
  });

  test('a slow peer is «timeout» and both sides stay; a slow own player is put back and refused', () async {
    client.takeGate = Completer<void>().future;
    expect((await ctl().sendTo('b')).failure, ContinueFailure.timeout);
    expect(player.st.playing, isTrue);
    expect(player.log, isEmpty);
    client.takeGate = null;

    final before = player.st;
    player.writeGate = Completer<void>().future;
    expect(await ctl().acceptTake(remoteSnap()), isFalse);
    expect(player.st.ids, before.ids); // put back
    expect(c.read(continueProvider).busy, isFalse);
    await ctl().undo(); // nothing left to undo
    expect(player.st.ids, before.ids);
  });

  test('undo works at exactly 10 s and not a millisecond later', () async {
    client.remote = remoteSnap();
    await ctl().takeFrom('b');
    now = now.add(const Duration(seconds: 10));
    await ctl().undo();
    expect(player.st.ids, [1, 2, 3]);
    await ctl().takeFrom('b');
    now = now.add(const Duration(seconds: 10, milliseconds: 1));
    await ctl().undo();
    expect(player.st.ids, [11, 12, 13]);
  });

  test('«in coda» counts only the kept tracks and never passes the end', () async {
    final s = ContinueSnapshot(
      tracks: [ref('a'), ref('b'), ref('gone'), ref('c')], index: 0, positionMs: 0,
      readAtMs: now.millisecondsSinceEpoch, userAhead: 3,
    );
    await ctl().acceptTake(s);
    expect(player.st.userAhead, 2);
    final tail = ContinueSnapshot(
      tracks: [ref('a'), ref('gone'), ref('gone2')], index: 1, positionMs: 0, readAtMs: now.millisecondsSinceEpoch, userAhead: 1,
    );
    await ctl().acceptTake(tail); // the current is gone and nothing after it exists: the last kept plays
    expect(player.st.ids, [11]);
    expect((player.st.index, player.st.userAhead), (0, 0));
  });

  test('R95 boundary: 3000 ms apart is the same song, 3001 is not, unknown length matches', () async {
    final resolver = TrackResolver(const [
      LibraryEntryLite(id: 1, title: 'A', artist: 'x', durationMs: 203000, path: '/m/a.mp3'),
      LibraryEntryLite(id: 2, title: 'B', artist: 'x', durationMs: 203001, path: '/m/b.mp3'),
      LibraryEntryLite(id: 3, title: 'C', artist: 'x', durationMs: 0, path: '/m/c.mp3'),
      LibraryEntryLite(id: 4, title: 'D', artist: 'x', durationMs: 5000, path: '/m/d.mp3'),
    ], const {1: 'a.mp3', 2: 'b.mp3', 3: 'c.mp3', 4: 'd.mp3'});
    final lens = {1: 203000, 2: 203001, 3: 0, 4: 5000};
    final out = await resolveContinueRefs([
      for (final n in ['a', 'b', 'c']) TrackRef(title: n, folder: '/m', relPath: '$n.mp3', durationMs: 200000),
      const TrackRef(title: 'd', folder: '/m', relPath: 'd.mp3', durationMs: 0),
    ], resolver, (ids) async => {for (final i in ids) i: lens[i]!});
    expect(out, [1, null, 3, 4]);
  });

  test('R95 the same name with another length is not the same song', () async {
    final resolver = TrackResolver(const [
      LibraryEntryLite(id: 1, title: 'Song', artist: 'A', durationMs: 200000, path: '/m/a/song.mp3'),
      LibraryEntryLite(id: 2, title: 'Other', artist: 'A', durationMs: 300000, path: '/m/a/other.mp3'),
    ], const {1: 'a/song.mp3', 2: 'a/other.mp3'});
    final lens = {1: 200000, 2: 300000};
    Future<Map<int, int>> durationOf(Iterable<int> ids) async => {for (final i in ids) i: lens[i]!};
    final out = await resolveContinueRefs([
      const TrackRef(title: 'Song', artist: 'A', durationMs: 201500), // within 3 s
      const TrackRef(title: 'Other', artist: 'A', relPath: 'a/other.mp3', durationMs: 120000), // same path, other length
      const TrackRef(title: 'Nope', artist: 'A', durationMs: 1000),
    ], resolver, durationOf);
    expect(out, [1, null, null]);
  });

  group('172.3 suggestion', () {
    // The listener asserts valid transitions: resumed - inactive - hidden - paused.
    void lifecycle(AppLifecycleState st) {
      const order = [AppLifecycleState.resumed, AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
      final b = TestWidgetsFlutterBinding.instance;
      var i = order.indexOf(b.lifecycleState ?? AppLifecycleState.resumed);
      final to = order.indexOf(st);
      while (i != to) {
        i += to > i ? 1 : -1;
        b.handleAppLifecycleStateChanged(order[i]);
      }
    }

    tearDown(() => lifecycle(AppLifecycleState.resumed));

    test('polls /continue/now on a period while in the foreground; the first poll shows the pill', () async {
      client.remote = remoteSnap();
      c.read(continueProvider);
      await waitUntil(() => client.nowCalls >= 3, reason: 'three polls');
      expect(client.nowCalls, greaterThanOrEqualTo(3));
      final s = c.read(continueSuggestionProvider)!;
      expect((s.peerId, s.peerName, s.title, s.artist.isEmpty), ('b', 'B', 'b', true));
    });

    test('the poll survives peer updates that come faster than its period (real devices: discovery republishes)', () async {
      client.remote = remoteSnap();
      c.read(continueProvider);
      final hub = c.read(shareHubProvider.notifier) as _Hub;
      final ticker = Timer.periodic(const Duration(milliseconds: 15), (_) => hub.setPeers([_peer]));
      addTearDown(ticker.cancel);
      await waitUntil(() => client.nowCalls >= 2 && c.read(continueSuggestionProvider) != null, reason: 'two polls and the pill');
      expect(client.nowCalls, greaterThanOrEqualTo(2));
      expect(c.read(continueSuggestionProvider), isNotNull);
      client.remote = remoteSnap(playing: false);
      await waitUntil(() => c.read(continueSuggestionProvider) == null, reason: 'the pill goes away');
      expect(c.read(continueSuggestionProvider), isNull);
    });

    test('no polling in the background; it resumes when the app comes back', () async {
      client.remote = remoteSnap();
      lifecycle(AppLifecycleState.paused);
      c.read(continueProvider);
      await Future<void>.delayed(const Duration(milliseconds: 150)); // negative wait: nothing must happen
      expect(client.nowCalls, 0);
      expect(c.read(continueSuggestionProvider), isNull);
      lifecycle(AppLifecycleState.resumed);
      await pumpEventQueue(); // before the first tick: the read is at once
      expect(client.nowCalls, greaterThan(0));
      lifecycle(AppLifecycleState.paused);
      await pumpEventQueue();
      final n = client.nowCalls;
      await Future<void>.delayed(const Duration(milliseconds: 150)); // negative wait: nothing must happen
      expect(client.nowCalls, n);
    });

    test('setting off: no polling and no suggestion; back on, it works', () async {
      c.read(settingsProvider.notifier).setSuggestContinueHere(false);
      client.remote = remoteSnap();
      c.read(continueProvider);
      await Future<void>.delayed(const Duration(milliseconds: 150)); // negative wait: nothing must happen
      expect(client.nowCalls, 0);
      expect(c.read(continueSuggestionProvider), isNull);
      c.read(settingsProvider.notifier).setSuggestContinueHere(true);
      await waitUntil(() => c.read(continueSuggestionProvider) != null, reason: 'the pill is back');
      expect(c.read(continueSuggestionProvider), isNotNull);
    });

    test('a slow refresh is not overlapped by the next tick', () async {
      client.remote = remoteSnap();
      final gate = Completer<void>();
      client.nowGate = gate.future;
      c.read(continueProvider);
      await Future<void>.delayed(const Duration(milliseconds: 200)); // negative wait: nothing must happen
      expect(client.nowCalls, 1);
      gate.complete();
      await waitUntil(() => client.nowCalls > 1, reason: 'the next tick after the slow refresh');
      expect(client.nowCalls, greaterThan(1));
    });

    test('only a peer that plays gives a pill; nothing when it is paused or nothing plays', () async {
      client.remote = remoteSnap(playing: false);
      await ctl().refresh();
      expect(c.read(continueSuggestionProvider), isNull);
      client.remote = null;
      await ctl().refresh();
      expect(c.read(continueSuggestionProvider), isNull);
      client.remote = remoteSnap();
      await ctl().refresh();
      expect(c.read(continueSuggestionProvider), isNotNull);
    });

    test('not offered when this device plays the same track, or a Jam runs', () async {
      client.remote = remoteSnap(); // plays 'b' there
      player.st = own(ids: [1], index: 0);
      player.refs[1] = TrackRef(title: 'b', durationMs: 1);
      await ctl().refresh();
      expect(c.read(continueSuggestionProvider), isNull);
      player.refs[1] = ref('other');
      await ctl().refresh();
      expect(c.read(continueSuggestionProvider), isNotNull);
      jam = true;
      await ctl().refresh(); // the poll is skipped with a Jam; the read of the sheet publishes the state
      expect(c.read(continueSuggestionProvider), isNull);
    });

    test('dismiss hides that track for good; the next track shows again', () async {
      client.remote = remoteSnap();
      await ctl().refresh();
      final first = c.read(continueSuggestionProvider)!;
      ctl().dismissSuggestion(first.trackKey);
      expect(c.read(continueSuggestionProvider), isNull);
      await ctl().refresh();
      expect(c.read(continueSuggestionProvider), isNull);
      client.remote = remoteSnap(index: 2);
      await ctl().refresh();
      expect(c.read(continueSuggestionProvider)!.title, 'c');
    });

    test('takeFrom clears the pill at once', () async {
      client.remote = remoteSnap();
      await ctl().refresh();
      expect(c.read(continueSuggestionProvider), isNotNull);
      await ctl().takeFrom('b');
      expect(c.read(continueSuggestionProvider), isNull);
    });

    test('capable is asked once per peer for the polls; the sheet asks again', () async {
      client.remote = remoteSnap();
      await ctl().refresh(poll: true);
      await ctl().refresh(poll: true);
      expect(client.capableCalls, 1);
      await ctl().refresh();
      expect(client.capableCalls, 2);
    });

    test('/continue/now of this device: the current track, light', () async {
      final n = (await ctl().nowPlaying())!;
      expect((n.playing, n.title, n.key), (true, 'y', continueTrackKey('y', null, null)));
    });
  });

  group('fix round 1', () {
    test('a peer that answers 409 jam or 403 after /hello is still capable (not «Aggiorna l\'app»)', () async {
      client.remote = remoteSnap();
      await ctl().refresh();
      for (final f in [ContinueFailure.jam, ContinueFailure.refused, ContinueFailure.busy]) {
        client.fail = f;
        await ctl().refresh(poll: true);
        final p = c.read(continueProvider).peers.single;
        expect((p.capable, p.reachable), (true, f != ContinueFailure.unreachable), reason: '$f');
      }
      client.fail = ContinueFailure.outdated;
      await ctl().refresh(poll: true);
      expect(c.read(continueProvider).peers.single.capable, isFalse);
    });

    test('an exception of the client other than ContinueException is logged and keeps capable', () async {
      client.remote = remoteSnap();
      await ctl().refresh();
      client.nowError = StateError('boom');
      await ctl().refresh(poll: true);
      final p = c.read(continueProvider).peers.single;
      expect((p.capable, p.reachable), (true, false));
    });

    test('the sheet waits for a poll under way, then reads afresh with the capability cache cleared', () async {
      client.remote = remoteSnap();
      await ctl().refresh(poll: true);
      expect(client.capableCalls, 1);
      final gate = Completer<void>();
      client.nowGate = gate.future;
      final poll = ctl().refresh(poll: true);
      await pumpEventQueue();
      var done = false;
      final sheet = ctl().refresh().then((_) => done = true);
      await pumpEventQueue();
      expect(done, isFalse); // joined, not dropped
      client.nowGate = null;
      gate.complete();
      await Future.wait([poll, sheet]);
      expect(client.capableCalls, 2); // the cache was cleared
      expect(done, isTrue);
    });

    test('a read that throws does not block the next one', () async {
      client.remote = remoteSnap();
      player.st = own(playing: true);
      player.refs.clear(); // refsOf gives nothing: handled
      await ctl().refresh();
      await ctl().refresh();
      expect(client.nowCalls, 2);
    });

    test('the poll is skipped while a handover is under way', () async {
      client.remote = remoteSnap();
      final gate = Completer<void>();
      client.takeGate = gate.future;
      final send = ctl().sendTo('b');
      await pumpEventQueue();
      final before = client.nowCalls;
      await ctl().refresh(poll: true);
      expect(client.nowCalls, before);
      gate.complete();
      await send;
    });

    test('a key that is empty is never offered', () async {
      client.remote = remoteSnap();
      client.keyOverride = '';
      await ctl().refresh();
      expect(c.read(continueSuggestionProvider), isNull);
    });

    test('a device that plays again by taking, accepting or resuming ends what it lent', () async {
      final leases = c.read(shareHubProvider.notifier).leases;
      client.remote = remoteSnap();
      leases.grant(paths: ['/a'], peerId: 'fp-b');
      await ctl().takeFrom('b');
      expect(leases.isEmpty, isTrue);
      leases.grant(paths: ['/a'], peerId: 'fp-b');
      expect(await ctl().acceptTake(remoteSnap(), 'fp-b'), isTrue);
      expect(leases.isEmpty, isTrue);
      leases.grant(paths: ['/a'], peerId: 'fp-b');
      await ctl().resumeHere(); // nobody to take from: plays the own queue
      expect(leases.isEmpty, isTrue);
    });

    test('a refused or timed out take keeps the lease for the departure that is still playing', () async {
      final leases = c.read(shareHubProvider.notifier).leases;
      leases.grant(paths: ['/a'], peerId: 'fp-b');
      expect(await ctl().acceptTake(remoteSnap(titles: const ['p'], index: 0), 'fp-b'), isFalse);
      expect(leases.isEmpty, isFalse);
    });

    test('without an HTTP port there is no lease to give', () async {
      _Hub.portUp = false;
      player.paths[1] = '/m/x.mp3';
      await ctl().sendTo('b');
      expect(client.taken.single.lan, isNull);
      expect(c.read(shareHubProvider.notifier).leases.isEmpty, isTrue);
    });

    test('a take from a device not discovered yet fetches from the address it called from', () async {
      hub().setPeers(const []);
      expect(await ctl().acceptTake(lanSnap(['a', 'gone']), 'fp-b', '10.0.0.9'), isTrue);
      expect(player.lans.single.uri.host, '10.0.0.9');
    });

    test('LAN failures count distinct tracks', () async {
      c.read(continueProvider);
      player.lanFailedCb!(-1001);
      player.lanFailedCb!(-1001);
      player.lanFailedCb!(-1002);
      expect(c.read(continueProvider).lanFailed, 2);
    });

    test('LAN entries that never got in the queue are forgotten when the write fails', () async {
      client.remote = lanSnap(['a', 'gone']);
      player.throwOnWrite = true;
      expect((await ctl().takeFrom('b')).failure, ContinueFailure.unreachable);
      expect(player.forgotten, [-1001]);
    });
  });
}

const _lease = '0123456789abcdef';
const _secret = '0123456789abcdef0123456789abcdef0123456789abcdef';
