import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/backup/track_resolver.dart';
import 'package:codecore/services/backup/user_data.dart';
import 'package:codecore/core/import_row.dart' show LibraryEntryLite;
import 'package:codecore/services/share/continue_routes.dart';
import 'package:codecore/services/share/continue_snapshot.dart';
import 'package:codecore/services/share/discovery.dart' show Peer;
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

TrackRef ref(String t, {int ms = 200000}) => TrackRef(title: t, folder: '/m', relPath: '$t.mp3', durationMs: ms);

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState(peers: [_peer]);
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
  final Map<String, int> have;
  bool network;
  final refs = <int, TrackRef>{};
  final log = <String>[];

  @override
  PlayerState read() => st;

  @override
  Future<Map<int, TrackRef>> refsOf(List<int> ids) async => {for (final i in ids) if (refs[i] != null) i: refs[i]!};

  @override
  Future<List<int?>> resolve(List<TrackRef> r) async => [
        for (final t in r)
          t.streamKey != null ? (network ? -100 - t.title.length : null) : have[t.title],
      ];

  @override
  Future<void> write(PlayerState s, {required bool play}) async {
    log.add('write');
    st = PlayerState(
      ids: s.ids, index: s.index, position: s.position, playing: play, userAhead: s.userAhead,
      shuffle: s.shuffle, repeat: s.repeat, context: s.context, volume: s.volume,
    );
  }

  @override
  Future<void> pause() async {
    log.add('pause');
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
  final taken = <ContinueSnapshot>[];
  final pins = <String?>[];
  int released = 0;

  void _check(ContinueFailure? f) {
    if (f != null) throw ContinueException(f);
  }

  @override
  Future<ContinueSnapshot?> state(Peer peer, {String? pin}) async {
    pins.add(pin);
    _check(fail);
    return remote;
  }

  @override
  Future<void> take(Peer peer, ContinueSnapshot s, {String? pin}) async {
    pins.add(pin);
    _check(fail);
    taken.add(s);
  }

  @override
  Future<void> release(Peer peer, {String? pin}) async {
    _check(failRelease ?? fail);
    released++;
  }

  @override
  Future<bool> capable(Peer peer) async => true;
}

PlayerState own({List<int> ids = const [1, 2, 3], int index = 1, int ms = 30000, bool playing = true}) => PlayerState(
      ids: ids, index: index, position: Duration(milliseconds: ms), playing: playing, userAhead: 0,
      shuffle: false, repeat: PlayRepeat.off, context: null, volume: 0.5,
    );

void main() {
  late FakePlayer player;
  late FakeClient client;
  late DateTime now;
  late bool jam;
  late ProviderContainer c;

  ContinueController ctl() => c.read(continueProvider.notifier);

  setUp(() {
    now = DateTime.utc(2026, 12, 1, 10);
    jam = false;
    client = FakeClient();
    player = FakePlayer(own(), {'a': 11, 'b': 12, 'c': 13});
    player.refs.addAll({1: ref('x'), 2: ref('y'), 3: ref('z')});
    c = ProviderContainer(overrides: [
      shareHubProvider.overrideWith(_Hub.new),
      trustedDevicesProvider.overrideWith(_Trusted.new),
      continuePlayerProvider.overrideWithValue(player),
      continueClientProvider.overrideWithValue(client),
      continueClockProvider.overrideWithValue(() => now),
      continueJamActiveProvider.overrideWithValue(() => jam),
    ]);
    addTearDown(c.dispose);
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

  test('an incoming take is applied with an undo, an empty one is refused', () async {
    final before = player.st;
    expect(await ctl().acceptTake(remoteSnap()), isTrue);
    expect(player.st.ids, [11, 12, 13]);
    await ctl().undo();
    expect(player.st.ids, before.ids);
    expect(await ctl().acceptTake(remoteSnap(titles: const ['p'], index: 0)), isFalse);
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
}
