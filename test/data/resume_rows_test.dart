import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/home_sections.dart';
import 'package:codecore/data/play_context_kind.dart';
import 'package:codecore/data/repositories/library_entries.dart';
import '../support/library_entry_fakes.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

Track track(int id, {int kind = 0, int? lastPlayedAt}) => Track(hiddenByFolder: false, excludeFromStats: false,
  saved: false,
  coverSource: 0,
  id: id,
  path: '/m/$id.mp3',
  title: 'Song $id',
  albumKey: 'k',
  durationMs: 180000,
  format: 'mp3',
  sizeBytes: 1,
  mtimeMs: 1,
  hasCover: false,
  isFavorite: false,
  enrichStatus: 0,
  userEdited: false,
  missing: false,
  ignored: false,
  kind: kind,
  addedAt: 1,
  playCount: 0,
  lastPlayedAt: lastPlayedAt,
);

LibraryEntry entry(
  String id,
  int played, [
  LibraryKind k = LibraryKind.album,
]) => fakeEntry(k, id, id, played: played);

SavedRadio radio(int? played) => SavedRadio(
  stationId: 's',
  name: 'R',
  streamUrl: 'u',
  homepage: '',
  faviconUrl: '',
  countryCode: '',
  state: '',
  tags: '',
  codec: '',
  bitrate: 0,
  hls: false,
  position: 0,
  addedAt: 1,
  lastPlayedAt: played,
  unreachable: false,
);

void main() {
  test('a stored index is decoded in one place: null or unknown reads as the library', () {
    expect(
      PlayContextKind.fromIndex(PlayContextKind.radio.index),
      PlayContextKind.radio,
    );
    // Stored by index: a new kind goes last (jam, phase 251).
    expect(
      PlayContextKind.fromIndex(PlayContextKind.values.length - 2),
      PlayContextKind.daylist,
    );
    expect(
      PlayContextKind.fromIndex(PlayContextKind.values.length - 1),
      PlayContextKind.jam,
    );
    for (final raw in [null, -1, PlayContextKind.values.length, 9999]) {
      expect(
        PlayContextKind.fromIndex(raw),
        PlayContextKind.library,
        reason: '$raw',
      );
    }
  });

  test(
    'a radio listen makes no tile of its own: the stations give the radio tile',
    () {
      final items = recentResumeItems(
        plays: [
          (kind: PlayContextKind.radio, track: track(1), at: 50, name: 'R', uuid: null),
        ],
      );
      expect(items, isEmpty);
    },
  );

  test('distinct things of every kind, the most recent first', () {
    final items = recentResumeItems(
      plays: [
        (kind: PlayContextKind.library, track: track(1), at: 50, name: null, uuid: null),
        (kind: PlayContextKind.daylist, track: track(2), at: 40, name: null, uuid: null),
      ],
      resumable: [
        track(5, lastPlayedAt: 10),
        track(6, kind: 1, lastPlayedAt: 60),
      ],
      entries: [
        entry('a', 30),
        entry('b', 20),
        entry('p', 5, LibraryKind.playlist),
      ],
      radios: [radio(45)],
    );
    expect(items.map((i) => i.area), [
      ResumeArea.podcast,
      ResumeArea.track,
      ResumeArea.radio,
      ResumeArea.daylist,
      ResumeArea.album,
      ResumeArea.album,
      ResumeArea.track,
      ResumeArea.playlist,
    ]);
    expect(items.map((i) => i.at), [60, 50, 45, 40, 30, 20, 10, 5]);
  });

  test('the same thing played twice is one item, and at most 8 are kept', () {
    final once = recentResumeItems(
      plays: [
        (kind: PlayContextKind.library, track: track(1), at: 50, name: null, uuid: null),
      ],
      resumable: [track(1, lastPlayedAt: 70)],
    );
    expect(once.single.at, 70);
    final many = recentResumeItems(
      entries: [for (var i = 0; i < 12; i++) entry('a$i', i + 1)],
    );
    expect(many, hasLength(8));
    expect(many.first.entry!.id, 'a11');
  });

  test(
    'without the daylist card the daylist is an item, with it it is not',
    () {
      final plays = [
        (kind: PlayContextKind.daylist, track: track(2), at: 40, name: null, uuid: null),
      ];
      expect(recentResumeItems(plays: plays).single.area, ResumeArea.daylist);
      expect(recentResumeItems(plays: plays, daylist: false), isEmpty);
    },
  );

  test('the playing queue wins its area and carries its place', () {
    final items = recentResumeItems(
      current: track(1),
      queue: [track(0), track(1), track(2)],
      plays: [
        (kind: PlayContextKind.library, track: track(9), at: 99, name: null, uuid: null),
      ],
      resumable: [track(1, lastPlayedAt: 3)],
    );
    expect(items, hasLength(2));
    expect((items.first.queueIndex, items.first.queueLength), (1, 3));
    expect(items.first.track!.id, 1);
    expect(items.last.track!.id, 9);
  });

  test('nothing played: no items', () {
    expect(recentResumeItems(), isEmpty);
  });

  for (final queueKind in [
    PlayContextKind.album,
    PlayContextKind.playlist,
    PlayContextKind.radio,
  ]) {
    test(
      'a queue playing $queueKind does not make an item without its entry',
      () {
        final items = recentResumeItems(
          current: track(1),
          queue: [track(1)],
          queueKind: queueKind,
        );
        expect(
          items,
          isEmpty,
          reason: 'album, playlist and radio tiles need their entry or station',
        );
      },
    );
  }

  test('an album in the queue takes its tile from the entries', () {
    final items = recentResumeItems(
      current: track(1),
      queue: [track(1)],
      queueKind: PlayContextKind.album,
      entries: [entry('a', 30)],
    );
    expect(items.single.area, ResumeArea.album);
    expect(items.single.entry!.id, 'a');
    expect(items.single.queueIndex, isNull);
  });

  test('a daylist in the queue carries its place', () {
    final items = recentResumeItems(
      current: track(1),
      queue: [track(1), track(2)],
      queueKind: PlayContextKind.daylist,
    );
    expect(items.single.area, ResumeArea.daylist);
    expect(items.single.queueIndex, 0);
  });

  test('entries without a last play are skipped, artists never show', () {
    final items = recentResumeItems(
      entries: [
        fakeEntry(LibraryKind.album, 'none', 'none'),
        entry('ok', 5),
        entry('artist', 99, LibraryKind.artist),
      ],
    );
    expect(items.map((i) => i.entry!.id), ['ok']);
  });

  test('a radio played shows, the latest of the plays wins', () {
    final items = recentResumeItems(radios: [radio(5)]);
    expect(items.single.radio!.name, 'R');
  });

  test('a podcast play gives the track tile, a radio never played (no last play) is absent', () {
    final items = recentResumeItems(
      plays: [
        (
          kind: PlayContextKind.podcast,
          track: track(3, kind: 1),
          at: 7,
          name: null,
          uuid: null,
        ),
      ],
      radios: [radio(null)],
    );
    expect(items.single.area, ResumeArea.podcast);
    expect(items.single.track!.id, 3);
  });

  LibraryEntry album(String key, String title, int played) => fakeEntry(LibraryKind.album, key, title, played: played);
  Track inAlbum(int id, String key) => track(id).copyWith(albumKey: key);

  test('an album played as an album shows once, with the entry of its key', () {
    final items = recentResumeItems(
      plays: [
        (
          kind: PlayContextKind.album,
          track: inAlbum(1, 'x'),
          at: 10,
          name: 'X',
          uuid: null,
        ),
      ],
      entries: [album('x', 'X', 12), album('y', 'Y', 9)],
    );
    expect(items.map((i) => i.entry!.id), ['x', 'y']);
    expect(items.first.at, 12);
  });

  test('a playlist play finds its playlist by name; without a play the entries decide', () {
    final withPlay = recentResumeItems(
      plays: [
        (kind: PlayContextKind.playlist, track: track(1), at: 10, name: 'A', uuid: null),
      ],
      entries: [
        entry('A', 10, LibraryKind.playlist),
        entry('B', 90, LibraryKind.playlist),
      ],
    );
    expect(withPlay.map((i) => i.entry!.title), ['B', 'A']);
    final without = recentResumeItems(
      entries: [entry('B', 90, LibraryKind.playlist)],
    );
    expect(without.single.entry!.title, 'B');
  });

  test('the song that plays is not offered again by the daylist or the resumable ones', () {
    final items = recentResumeItems(
      current: track(1),
      queue: [track(1)],
      queueKind: PlayContextKind.daylist,
      plays: [
        (kind: PlayContextKind.library, track: track(1), at: 99, name: null, uuid: null),
      ],
      resumable: [track(1, lastPlayedAt: 98)],
    );
    expect(items.map((i) => i.area), [ResumeArea.daylist]);
  });

  group('progress of the ring', () {
    test('the playing queue is index+1 over length; a playing album or playlist too', () {
      final queue = [for (var i = 1; i <= 10; i++) track(i)];
      final playing = recentResumeItems(current: queue[2], queue: queue, queueKind: PlayContextKind.library);
      expect(playing.single.progress, closeTo(0.3, 1e-9));
      final album = recentResumeItems(
        current: queue[3],
        queue: queue,
        queueKind: PlayContextKind.album,
        plays: [(kind: PlayContextKind.album, track: track(4), at: 5, name: 'k', uuid: null)],
        entries: [entry('k', 1)],
      );
      expect(album.single.progress, closeTo(0.4, 1e-9));
      expect(album.single.lastTrackId, isNull);
    });

    test('an album not playing keeps the last track to place, no progress yet', () {
      final i = recentResumeItems(
        plays: [(kind: PlayContextKind.album, track: track(4), at: 5, name: 'k', uuid: null)],
        entries: [entry('k', 1)],
      ).single;
      expect(i.lastTrackId, 4);
      expect(i.progress, isNull);
      expect(i.withProgress(.4).progress, .4);
    });

    test('track and podcast: saved position over the played part; short track without a point 0; radio none', () {
      final t = track(1).copyWith(durationMs: 1000000, resumePositionMs: const Value(250000));
      final p = track(2, kind: 1).copyWith(durationMs: 100000, resumePositionMs: const Value(50000));
      final short = track(3);
      final items = recentResumeItems(
        resumable: [t, p, short.copyWith(lastPlayedAt: const Value(3))],
        radios: [radio(1)],
      );
      double? of(int id) => items.firstWhere((i) => i.track?.id == id).progress;
      expect(of(1), closeTo(.25, 1e-9));
      expect(of(2), closeTo(.5, 1e-9));
      expect(of(3), 0);
      expect(items.firstWhere((i) => i.area == ResumeArea.radio).progress, isNull);
    });
  });
}
