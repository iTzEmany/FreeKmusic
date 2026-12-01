import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/backup/user_data.dart';
import 'package:codecore/services/share/continue_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

TrackRef _ref(int i) => i.isOdd
    ? TrackRef(streamKey: 'youtube:id$i', title: 'T$i', artist: 'A', durationMs: 1000 * i)
    : TrackRef(folder: '/m', relPath: 'a/$i.mp3', title: 'T$i', artist: 'A', durationMs: 1000 * i, sha256: 'ab$i');

ContinueSnapshot? _build({int n = 30, int index = 4, bool playing = true, TrackRef? Function(int)? refOf, DateTime? now}) =>
    buildContinueSnapshot(
      ids: [for (var i = 0; i < n; i++) i],
      index: index,
      position: const Duration(seconds: 12),
      playing: playing,
      userAhead: 3,
      shuffle: true,
      repeat: PlayRepeat.one,
      context: (kind: 2, name: 'Mix'),
      volume: 0.4,
      refOf: refOf ?? _ref,
      now: now ?? DateTime.fromMillisecondsSinceEpoch(1000000),
    );

void main() {
  test('30 tracks, 3 up next, shuffle, repeat one, volume 40% survive the round trip', () {
    final s = _build()!;
    final b = ContinueSnapshot.fromJson(s.toJson())!;
    expect(b.tracks.length, 30);
    expect(b.tracks[3].streamKey, 'youtube:id3');
    expect(b.tracks[4].sha256, 'ab4');
    expect((b.index, b.positionMs, b.userAhead, b.shuffle, b.repeat, b.volume), (4, 12000, 3, true, PlayRepeat.one, 0.4));
    expect((b.contextKind, b.contextName, b.readAtMs, b.title), (2, 'Mix', 1000000, 'T4'));
  });

  test('800 ms later it is 0.8 s ahead when playing, identical when paused', () {
    final later = DateTime.fromMillisecondsSinceEpoch(1000800);
    expect(_build()!.positionAt(later), const Duration(milliseconds: 12800));
    expect(_build(playing: false)!.positionAt(later), const Duration(seconds: 12));
    expect(_build()!.positionAt(DateTime.fromMillisecondsSinceEpoch(5)), const Duration(seconds: 12)); // clock went back
  });

  test('tracks without a portable ref are left out and the index follows', () {
    final s = _build(refOf: (i) => i < 2 ? null : _ref(i))!;
    expect((s.tracks.length, s.index, s.title), (28, 2, 'T4'));
    final gone = _build(index: 1, refOf: (i) => i < 2 ? null : _ref(i))!;
    expect((gone.index, gone.positionMs), (0, 0)); // the current one is gone: next one, from the start
    expect(_build(refOf: (_) => null), isNull);
  });

  test('more than 5000 tracks are cut from the current one', () {
    final s = _build(n: 6000, index: 100)!;
    expect((s.tracks.length, s.index, s.title), (5000, 0, 'T100'));
  });

  test('malformed or over-limit JSON gives null, never throws', () {
    final good = _build()!.toJson();
    Map<String, Object?> with_(String k, Object? v) => {...good, k: v};
    final bad = <Object?>[
      null, 'x', 5, <String, Object?>{},
      with_('tracks', []), with_('tracks', 'no'), with_('tracks', List.filled(5001, {'title': 'x'})),
      with_('tracks', [5]), with_('tracks', [{'title': 'x' * 5000}]),
      with_('index', 30), with_('index', -1), with_('index', '4'),
      with_('positionMs', -1), with_('readAtMs', 1.5), with_('userAhead', 30),
      with_('volume', 1.5), with_('volume', double.nan), with_('volume', 'x'),
      with_('repeat', 'sometimes'), with_('shuffle', 1), with_('playing', null),
      with_('contextKind', 'x'), with_('contextName', 'n' * 600),
    ];
    for (final j in bad) {
      expect(ContinueSnapshot.fromJson(j), isNull, reason: '$j');
    }
  });
}
