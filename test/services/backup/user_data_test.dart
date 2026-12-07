import 'package:codecore/services/online/credits.dart';
import 'dart:convert';

import 'package:codecore/services/backup/user_data.dart';
import 'package:codecore/services/share/collection_sync.dart';
import 'package:flutter_test/flutter_test.dart';

UserData sample() => const UserData(
      createdAt: 5,
      tracks: [
        TrackUserData(
          ref: TrackRef(
              folder: '/music',
              relPath: 'a/b.mp3',
              title: 'B',
              artist: 'A',
              durationMs: 1000,
              sha256: 'ff'),
          favorite: true,
          edit: TrackEditData(title: 'B2', artist: 'A2', year: 1999),
          lyricsPlain: 'la la',
          playCount: 3,
          lastPlayedAt: 9,
        ),
      ],
      playlists: [
        PlaylistData(name: 'Mix', createdAt: 1, items: [
          TrackRef(title: 'B', artist: 'A', durationMs: 1000),
          TrackRef(title: 'C'),
        ]),
      ],
      imports: [
        ImportData(
          playlistName: 'Mix',
          sourceName: 'mix.csv',
          createdAt: 2,
          status: 2,
          rows: [
            ImportRowData(
                rowIndex: 0, title: 'B', artists: 'A;Z', status: 2, isrc: 'X')
          ],
        ),
      ],
    );

void main() {
  test('JSON round trip keeps everything', () {
    final back = UserData.fromJson(
        jsonDecode(jsonEncode(sample().toJson())) as Map<String, dynamic>);
    expect(jsonEncode(back.toJson()), jsonEncode(sample().toJson()));
    final t = back.tracks.single;
    expect(t.favorite, isTrue);
    expect(t.edit!.year, 1999);
    expect(t.ref.relPath, 'a/b.mp3');
    expect(back.playlists.single.items.map((i) => i.title), ['B', 'C']);
    expect(back.imports.single.rows.single.artists, 'A;Z');
  });

  test('one mistyped track ref is skipped, the rest of the backup restores', () {
    final j = jsonDecode(jsonEncode(sample().toJson())) as Map<String, dynamic>;
    final good = (j['tracks'] as List).single as Map<String, dynamic>;
    j['tracks'] = [
      good,
      {...good, 'ref': {'title': 7}},
      'junk',
    ];
    (j['playlists'] as List).single['items'] = [
      {'title': 'ok'},
      {'title': 7},
    ];
    final back = UserData.fromJson(j);
    expect(back.tracks, hasLength(1));
    expect(back.playlists.single.items.map((i) => i.title), ['ok']);
  });

  test('a long artist (written by the app itself) does not drop the track from a restore', () {
    final j = jsonDecode(jsonEncode(sample().toJson())) as Map<String, dynamic>;
    final t = (j['tracks'] as List).single as Map<String, dynamic>;
    (t['ref'] as Map)['artist'] = 'a' * 600;
    final back = UserData.fromJson(j).tracks.single;
    expect(back.ref.artist, hasLength(600));
    expect([back.favorite, back.playCount, back.lyricsPlain], [true, 3, 'la la']);
  });

  test('a valid ref with mistyped other fields keeps the entry and drops only those fields', () {
    final j = jsonDecode(jsonEncode(sample().toJson())) as Map<String, dynamic>;
    final t = (j['tracks'] as List).single as Map<String, dynamic>;
    t.addAll({'lyricsPlain': 5, 'favorite': 'yes', 'playCount': 'x', 'edit': 5, 'handWritten': 1, 'lastPlayedAt': 'z'});
    final back = UserData.fromJson(j).tracks.single;
    expect(back.ref.title, 'B');
    expect([back.lyricsPlain, back.favorite, back.playCount, back.edit, back.lastPlayedAt], [null, false, 0, null, null]);
  });

  test('an unknown future format is refused', () {
    final j = sample().toJson()..['format'] = 2;
    expect(() => UserData.fromJson(j), throwsFormatException);
  });

  test('missing format is refused', () {
    expect(() => UserData.fromJson({'tracks': []}), throwsFormatException);
  });

  test('unknown extra fields are ignored', () {
    final j = jsonDecode(jsonEncode(sample().toJson())) as Map<String, dynamic>
      ..['future'] = {'x': 1};
    (j['tracks'] as List).first['whatever'] = 7;
    expect(UserData.fromJson(j).tracks, hasLength(1));
  });

  test('optional fields are omitted from the JSON', () {
    const t = TrackUserData(ref: TrackRef(title: 'x'));
    expect(t.toJson().keys, ['ref']);
  });

  test('credits and details travel; a track without them writes neither key', () {
    final t = TrackUserData(
      ref: const TrackRef(title: 'B'),
      credits: [TrackCredit('Ann', 'composer', 'deezer')],
      details: const TrackDetails(label: 'L', bpm: 120),
    );
    final back = TrackUserData.fromJson(jsonDecode(jsonEncode(t.toJson())) as Map<String, dynamic>);
    expect(back.credits.single.toJson(), {'name': 'Ann', 'role': 'composer', 'source': 'deezer'});
    expect((back.details!.label, back.details!.bpm), ('L', 120));
    final old = const TrackUserData(ref: TrackRef(title: 'B')).toJson();
    expect(old.containsKey('credits') || old.containsKey('details'), isFalse);
    final read = TrackUserData.fromJson(old);
    expect(read.credits, isEmpty);
    expect(read.details, isNull);
  });

  test('wrong-typed details in a backup do not break the reading', () {
    final t = TrackUserData.fromJson({
      'ref': {'title': 'B'},
      'details': {'label': 5, 'bpm': '120', 'explicit': 1},
    });
    expect((t.details!.label, t.details!.bpm, t.details!.explicit), (null, null, null));
  });

  test('hand-set cover fields round trip; an old track without them reads as automatic', () {
    const t = TrackUserData(ref: TrackRef(title: 'a'), coverSource: 2, coverKey: 'manual_x');
    final back = TrackUserData.fromJson(jsonDecode(jsonEncode(t.toJson())) as Map<String, dynamic>);
    expect((back.coverSource, back.coverKey), (2, 'manual_x'));
    for (final v in <Object>[99, '1', -1, 1.5]) {
      expect(TrackUserData.fromJson({'ref': {'title': 'a'}, 'coverSource': v}).coverSource, 0, reason: '$v');
    }
    final old = TrackUserData.fromJson({'ref': {'title': 'a'}, 'coverSource': 'x', 'coverKey': 5});
    expect((old.coverSource, old.coverKey), (0, null));
    expect(const TrackUserData(ref: TrackRef(title: 'a'), favorite: true).toJson().containsKey('coverSource'), isFalse);
  });

  test('an automatic cover key travels too (source 0), and an old file without it reads as no key', () {
    const t = TrackUserData(ref: TrackRef(title: 'a'), coverKey: 'auto_k');
    final back = TrackUserData.fromJson(jsonDecode(jsonEncode(t.toJson())) as Map<String, dynamic>);
    expect((back.coverSource, back.coverKey), (0, 'auto_k'));
    expect(TrackUserData.fromJson({'ref': {'title': 'a'}}).coverKey, isNull);
  });

  const uuid = '123e4567-e89b-42d3-a456-426614174000';
  final now = DateTime.now().millisecondsSinceEpoch;
  List<TombstoneData> parse(List<Object?> l) => latestTombstones(l);

  test('bad tombstone entries are dropped', () {
    final bad = parse([
      {'kind': 'nope', 'key': uuid, 'deletedAt': 1},
      {'kind': 'stream', 'key': 'youtube:abcdefghijk', 'deletedAt': 1},
      {'kind': 'playlist', 'key': '', 'deletedAt': 1},
      {'kind': 'playlist', 'key': uuid, 'deletedAt': 'x'},
      {'kind': 'playlist', 'key': uuid, 'deletedAt': 2},
      5,
    ]);
    expect(bad.map((e) => e.deletedAt), [2]);
  });

  test('a tombstone dated zero, negative or more than a day ahead is dropped', () {
    final day = const Duration(days: 1).inMilliseconds;
    expect(parse([
      for (final at in [0, -5, now + 2 * day]) {'kind': 'playlist', 'key': uuid, 'deletedAt': at},
    ]), isEmpty);
    expect(parse([{'kind': 'playlist', 'key': uuid, 'deletedAt': now}]), hasLength(1));
  });

  test('a tombstone key must fit its kind', () {
    expect(parse([
      {'kind': 'favoriteAlbum', 'key': 'unknown|/music', 'deletedAt': 1},
      {'kind': 'savedStream', 'key': 'youtube:short', 'deletedAt': 1},
      {'kind': 'favoriteStream', 'key': 'nothing', 'deletedAt': 1},
      {'kind': 'playlist', 'key': 'not-a-uuid', 'deletedAt': 1},
      {'kind': 'favoritePlaylist', 'key': 'not-a-uuid', 'deletedAt': 1},
    ]), isEmpty);
    expect(parse([
      {'kind': 'favoriteAlbum', 'key': 'artist|album', 'deletedAt': 1},
      {'kind': 'favoriteStream', 'key': 'youtube:abcdefghijk', 'deletedAt': 1},
      {'kind': 'favoritePlaylist', 'key': uuid, 'deletedAt': 1},
    ]), hasLength(3));
  });

  test('a repeated (kind, key) keeps the highest deletedAt', () {
    final r = parse([
      {'kind': 'playlist', 'key': uuid, 'deletedAt': 5},
      {'kind': 'playlist', 'key': uuid, 'deletedAt': 9},
      {'kind': 'playlist', 'key': uuid, 'deletedAt': 7},
    ]);
    expect(r.map((e) => e.deletedAt), [9]);
  });
}
