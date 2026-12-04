import 'dart:convert';

import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/backup/user_data.dart';
import 'package:codecore/services/share/continue_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

TrackRef _ref(int i) => i.isOdd
    ? TrackRef(streamKey: 'youtube:id$i', title: 'T$i', artist: 'A', durationMs: 300000 + i)
    : TrackRef(folder: '/m', relPath: 'a/$i.mp3', title: 'T$i', artist: 'A', durationMs: 300000 + i, sha256: 'ab$i');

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
    final t = DateTime.fromMillisecondsSinceEpoch(1000000);
    final b = ContinueSnapshot.fromJson(s.toJson(now: t), now: t)!;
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

  test('the age, not the clock of the sender, moves the position: a skew of minutes changes nothing', () {
    final sender = DateTime.fromMillisecondsSinceEpoch(1000000);
    final json = _build()!.toJson(now: sender.add(const Duration(milliseconds: 300))); // read 300 ms before sending
    expect(json['ageMs'], 300);
    // the receiver's clock is 5 minutes ahead of the sender's
    final received = DateTime.fromMillisecondsSinceEpoch(1000000 + 300000);
    final s = ContinueSnapshot.fromJson(json, now: received)!;
    expect(s.positionAt(received.add(const Duration(milliseconds: 500))), const Duration(milliseconds: 12800));
  });

  test('the position never passes the end of the track nor overflows', () {
    final short = ContinueSnapshot(
        tracks: [const TrackRef(title: 'x', durationMs: 10000)], index: 0, positionMs: 9000, readAtMs: 0);
    expect(short.positionAt(DateTime.fromMillisecondsSinceEpoch(5000)), const Duration(seconds: 10));
    final late = ContinueSnapshot(
        tracks: [const TrackRef(title: 'x', durationMs: 0)], index: 0, positionMs: kMaxContinueMs, readAtMs: 0);
    expect(late.positionAt(DateTime.fromMillisecondsSinceEpoch(8640000000000000)), const Duration(milliseconds: 2 * kMaxContinueMs));
  });

  test('5000 tracks are accepted, 5001 refused', () {
    final good = _build()!.toJson();
    Map<String, Object?> many(int n) => {...good, 'index': 0, 'userAhead': 0, 'tracks': List.filled(n, {'title': 'x'})};
    expect(ContinueSnapshot.fromJson(many(5000)), isNotNull);
    expect(ContinueSnapshot.fromJson(many(5001)), isNull);
  });

  test('a queue of 5000 realistic tracks is cut to fit the 1 MiB request, from the current track', () {
    final s = buildContinueSnapshot(
      ids: [for (var i = 0; i < 5000; i++) i],
      index: 10,
      position: Duration.zero,
      playing: true,
      userAhead: 0,
      shuffle: false,
      repeat: PlayRepeat.off,
      context: null,
      volume: 1,
      refOf: (i) => TrackRef(
          folder: '/home/user/Music', relPath: 'Artist Name/Album Title/${i.toString().padLeft(2, '0')} - A track title.mp3',
          title: 'A track title $i', artist: 'Artist Name', durationMs: 200000, sha256: 'a' * 64),
      now: DateTime.fromMillisecondsSinceEpoch(0),
    )!;
    expect(s.tracks.length, lessThan(5000));
    expect((s.index, s.title), (0, 'A track title 10'));
    expect(jsonEncode({'snapshot': s.toJson()}).length, lessThan(1024 * 1024));
  });

  test('userAhead larger than the queue is clamped; an index past the ids too', () {
    final s = buildContinueSnapshot(
      ids: [1, 2], index: 9, position: Duration.zero, playing: true, userAhead: 50, shuffle: false,
      repeat: PlayRepeat.off, context: null, volume: 1, refOf: _ref, now: DateTime.fromMillisecondsSinceEpoch(0),
    )!;
    expect((s.index, s.userAhead), (1, 1)); // at most the tracks there are
  });

  test('malformed or over-limit JSON gives null, never throws', () {
    final good = _build()!.toJson();
    Map<String, Object?> with_(String k, Object? v) => {...good, k: v};
    final bad = <Object?>[
      null, 'x', 5, <String, Object?>{},
      with_('tracks', []), with_('tracks', 'no'), with_('tracks', List.filled(5001, {'title': 'x'})),
      with_('tracks', [5]), with_('tracks', [{'title': 'x' * 5000}]),
      // a valid index, so the track entry itself is what is wrong
      with_('tracks', [...(good['tracks']! as List), 5]), with_('tracks', [...(good['tracks']! as List), {'title': 'x' * 5000}]),
      with_('index', 30), with_('index', -1), with_('index', '4'),
      with_('positionMs', -1), with_('ageMs', 1.5), with_('ageMs', -1), with_('ageMs', kMaxContinueMs + 1), with_('positionMs', 9200000000000000000), with_('positionMs', kMaxContinueMs + 1), with_('userAhead', 30),
      with_('volume', 1.5), with_('volume', double.nan), with_('volume', 'x'),
      with_('repeat', 'sometimes'), with_('shuffle', 1), with_('playing', null),
      with_('contextKind', 'x'), with_('contextName', 'n' * 600),
    ];
    for (final j in bad) {
      expect(ContinueSnapshot.fromJson(j), isNull, reason: '$j');
    }
  });

  test('lan round trips, is absent for a peer without it, and a malformed one is refused', () {
    final plain = ContinueSnapshot.fromJson(_build()!.toJson())!;
    expect(plain.lan, isNull);
    expect(plain.toJson().containsKey('lan'), isFalse);
    final s = _build()!.withLan(const ContinueLanInfo(port: 4242, lease: _lease, secret: _secret));
    final back = ContinueSnapshot.fromJson(s.toJson())!;
    expect((back.lan!.port, back.lan!.lease, back.lan!.secret), (4242, _lease, _secret));
    expect(back.lan!.uriOf('10.0.0.2', 3).toString(), 'http://10.0.0.2:4242/continue/$_lease/file/3');
    expect(back.lan!.headers, {'x-continue-file': _secret});
    final j = s.toJson();
    Map<String, Object> lan({int port = 1, String lease = _lease, String secret = _secret}) =>
        {'port': port, 'lease': lease, 'secret': secret};
    for (final bad in <Object?>[
      5,
      lan(port: 0),
      lan(port: 65536),
      lan(lease: ''),
      lan(lease: '../../x0123456789a'),
      lan(lease: '${_lease.substring(1)}\u0000'),
      lan(lease: 'ABCDEF0123456789'), // upper case: not what the departure makes
      lan(secret: '${_secret.substring(2)}\r\n'),
      lan(secret: _secret.substring(1)),
      {'port': 1, 'lease': _lease},
    ]) {
      expect(ContinueSnapshot.fromJson({...j, 'lan': bad}), isNull, reason: '$bad');
    }
    for (final port in [1, 65535]) {
      expect(ContinueSnapshot.fromJson({...j, 'lan': lan(port: port)})!.lan!.port, port);
    }
  });

  test('paths follow the tracks that are kept, including a cut', () {
    final s = buildContinueSnapshot(
      ids: [1, 2, 3], index: 0, position: Duration.zero, playing: true, userAhead: 0, shuffle: false,
      repeat: PlayRepeat.off, context: null, volume: 1,
      refOf: (i) => i == 2 ? null : _ref(i), pathOf: (i) => '/m/$i.mp3', now: DateTime.fromMillisecondsSinceEpoch(0),
    )!;
    expect(s.paths, ['/m/1.mp3', '/m/3.mp3']);
    expect(s.toJson().containsKey('paths'), isFalse);
  });

  group('servable', () {
    Map<String, Object?> withLan(Object? servable) {
      final j = _build(n: 10)!.toJson();
      return {
        ...j,
        'lan': {'port': 1, 'lease': _lease, 'secret': _secret, 'servable': ?servable},
      };
    }

    test('is run-length encoded and survives the round trip; absent stays null', () {
      final info = ContinueLanInfo(port: 1, lease: _lease, secret: _secret, servable: const [0, 1, 2, 5, 6, 7, 9]);
      expect(info.toJson()['servable'], [0, 3, 5, 3, 9, 1]);
      final s = ContinueSnapshot.fromJson(withLan([0, 3, 5, 3, 9, 1]))!;
      expect(s.lan!.servable, [0, 1, 2, 5, 6, 7, 9]);
      expect(ContinueSnapshot.fromJson(withLan(null))!.lan!.servable, isNull);
    });

    test('out of range, unsorted, overlapping or oversized lists are ignored (the old guessing)', () {
      for (final bad in <Object?>[
        [0, 11], [10, 1], [-1, 2], [3, 2, 4, 1], [5, 1, 2, 1], [0, 0], ['a', 1], [1], 'x', 5, [5, 0x7fffffffffffffff], [5, 0x7fffffffffffffff, 0, 1],
        [for (var i = 0; i < 2 * kMaxContinueTracks + 2; i++) 1],
      ]) {
        final s = ContinueSnapshot.fromJson(withLan(bad));
        expect(s, isNotNull, reason: '$bad');
        expect(s!.lan!.servable, isNull, reason: '$bad');
      }
    });
  });

  test('dropped travels together with a lease on the wire, and the list cap is exact', () {
    final s = _build(n: 6, index: 2, refOf: (i) => i == 3 ? null : _ref(i))!
        .withLan(const ContinueLanInfo(port: 1, lease: _lease, secret: _secret, servable: [0, 1]));
    final back = ContinueSnapshot.fromJson(s.toJson())!;
    expect(back.dropped, 1);
    expect(back.lan!.servable, [0, 1]);
    Map<String, Object?> j(int pairs) => {
          ..._build(n: kMaxContinueTracks)!.toJson(),
          'lan': {'port': 1, 'lease': _lease, 'secret': _secret, 'servable': [for (var i = 0; i < pairs; i++) ...[2 * i, 1]]},
        };
    expect(ContinueSnapshot.fromJson(j(2500))!.lan!.servable, hasLength(2500));
    final dropJson = {..._build()!.toJson(), 'dropped': kMaxContinueTracks * 10};
    expect(ContinueSnapshot.fromJson(dropJson), isNotNull);
    expect(ContinueSnapshot.fromJson({...dropJson, 'dropped': kMaxContinueTracks * 10 + 1}), isNull);
  });

  test('tracks cut by the size limit after the current one count as dropped', () {
    final s = buildContinueSnapshot(
      ids: [for (var i = 0; i < 5000; i++) i], index: 10, position: Duration.zero, playing: true, userAhead: 0,
      shuffle: false, repeat: PlayRepeat.off, context: null, volume: 1,
      refOf: (i) => TrackRef(
          folder: '/home/user/Music', relPath: 'Artist Name/Album Title/${i.toString().padLeft(2, '0')} - A track title.mp3',
          title: 'A track title $i', artist: 'Artist Name', durationMs: 200000, sha256: 'a' * 64),
      now: DateTime.fromMillisecondsSinceEpoch(0),
    )!;
    expect(s.dropped, 5000 - 10 - s.tracks.length);
    expect(s.dropped, greaterThan(0));
  });

  test('entries from the current one on that could not be described are counted as dropped', () {
    final s = _build(n: 6, index: 2, refOf: (i) => i == 2 || i == 4 || i == 0 ? null : _ref(i))!;
    expect(s.dropped, 2); // the current and a later one; the one behind it does not count
    expect(ContinueSnapshot.fromJson(s.toJson())!.dropped, 2);
    expect(_build()!.toJson().containsKey('dropped'), isFalse);
  });
}

const _lease = '0123456789abcdef';
const _secret = '0123456789abcdef0123456789abcdef0123456789abcdef';
