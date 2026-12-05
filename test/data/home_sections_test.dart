import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/home_sections.dart';
import 'package:codecore/data/repositories/library_entries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:flutter_test/flutter_test.dart';

AlbumSummary a(String t, {int? played, int added = 0, int plays = 0}) =>
    AlbumSummary(
      albumKey: t,
      title: t,
      artist: 'X',
      variousArtists: false,
      trackCount: 1,
      durationMs: 1,
      year: null,
      coverKey: null,
      lastPlayedAt: played,
      addedAt: added,
      playCount: plays,
    );

void main() {
  final now = DateTime(2026, 10, 15);
  int daysAgo(int d) => now.subtract(Duration(days: d)).millisecondsSinceEpoch;

  test('greeting by hour', () {
    expect(greetingForHour(7), Greeting.morning);
    expect(greetingForHour(12), Greeting.afternoon);
    expect(greetingForHour(17), Greeting.afternoon);
    expect(greetingForHour(18), Greeting.evening);
    expect(greetingForHour(2), Greeting.evening);
  });

  test('rediscover: many plays but idle for 60+ days, most played first', () {
    final r = rediscoverAlbums([
      a('old-loved', played: daysAgo(90), plays: 20),
      a('old-meh', played: daysAgo(90), plays: 1),
      a('fresh-loved', played: daysAgo(3), plays: 50),
      a('older-loved', played: daysAgo(200), plays: 30),
      a('never', plays: 0),
    ], now);
    expect(r.map((e) => e.title), ['older-loved', 'old-loved']);
  });

  test('recently added orders by addedAt', () {
    final r = recentlyAddedAlbums([a('x', added: 1), a('y', added: 7)], limit: 1);
    expect(r.single.title, 'y');
  });

  group('«Riprendi» finds a playlist by uuid, then by name (F-313)', () {
    final track = Track(hiddenByFolder: false, saved: false, coverSource: 0, id: 1, path: '/a.mp3', title: 'T', albumKey: 'k',
        durationMs: 1, format: 'mp3', sizeBytes: 1, mtimeMs: 1, hasCover: false, isFavorite: false, enrichStatus: 0,
        userEdited: false, missing: false, ignored: false, kind: 0, addedAt: 1, playCount: 0);
    LibraryEntry list(String name, String uuid) => LibraryEntry(
          kind: LibraryKind.playlist,
          id: uuid,
          title: name,
          count: 1,
          playlist: PlaylistSummary(
              Playlist(id: 1, name: name, createdAt: 1, updatedAt: 1, uuid: uuid), 1),
        );
    List<ResumeItem> resume(List<LibraryEntry> entries, {String? name, String? uuid}) => recentResumeItems(
          plays: [(kind: PlayContextKind.playlist, track: track, at: 50, name: name, uuid: uuid)],
          entries: entries,
        );

    test('after a rename the uuid still finds it', () {
      final r = resume([list('New name', 'u-1')], name: 'Old name', uuid: 'u-1');
      expect(r.single.entry!.title, 'New name');
    });

    test('an old play (no uuid) is found by name; a new playlist with the old name is not the renamed one', () {
      expect(resume([list('Mix', 'u-1')], name: 'Mix').single.entry!.id, 'u-1');
      expect(resume([list('Other', 'u-2'), list('Mix', 'u-3')], name: 'Mix', uuid: 'u-2').single.entry!.id, 'u-2');
    });

    test('a play with a uuid never matches by name: its playlist was deleted, a homonym is another one', () {
      expect(resume([list('Mix', 'u-3')], name: 'Mix', uuid: 'u-9'), isEmpty);
    });
  });
}
