// Flipped by F-1530 and F-1533 (fase 245)
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/import/m3u_reader.dart';
import 'package:codecore/services/share/share_m3u8.dart';
import 'package:flutter_test/flutter_test.dart';

Track _t(int i, {required String path, required String title, String? artist, int durationMs = 0, int kind = 2}) => Track(
  hiddenByFolder: false, excludeFromStats: false, saved: false, coverSource: 0, id: i, path: path,
  title: title, artist: artist, albumKey: 'k', durationMs: durationMs, format: 'mp3', sizeBytes: 1,
  mtimeMs: 1, hasCover: false, isFavorite: false, enrichStatus: 0, userEdited: false, missing: false,
  ignored: false, kind: kind, addedAt: 1, playCount: 0,
);

final _tracks = [
  _t(1, path: 'stream:youtube:dQw4w9WgXcQ', title: 'Never Gonna Give You Up', artist: 'Rick Astley', durationMs: 213000),
  _t(2, path: '/m/2.mp3', title: 'Più è meglio', artist: 'Fabri Fibra', durationMs: 0, kind: 0),
  _t(3, path: '/m/3.mp3', title: 'Hello, World', artist: null, durationMs: 1499, kind: 0),
];

void main() {
  test('shareM3u8Body: exact bytes today', () {
    expect(
      shareM3u8Body('Mix\nEstate', _tracks),
      '#EXTM3U\n'
      '#PLAYLIST:Mix Estate\n'
      '#EXTINF:213,Rick Astley - Never Gonna Give You Up\n'
      'https://music.youtube.com/watch?v=dQw4w9WgXcQ\n'
      '#EXTINF:-1,Fabri Fibra - Più è meglio\n'
      'https://music.youtube.com/search?q=Fabri+Fibra+Pi%C3%B9+%C3%A8+meglio\n'
      '#EXTINF:1,Hello, World\n'
      'https://music.youtube.com/search?q=Hello%2C+World\n',
    );
  });

  test('readM3u on the produced file: rows keep title, artist and seconds; http lines give no location', () {
    final p = readM3u('Mix.m3u8', shareM3u8Body('Mix Estate', _tracks));
    expect((p.name, p.skipped, p.kind), ('Mix Estate', 0, 'm3u'));
    expect([for (final r in p.rows) (r.title, r.artists.join('|'), r.durationMs, r.location)], [
      ('Never Gonna Give You Up', 'Rick Astley', 213000, 'stream:youtube:dQw4w9WgXcQ'),
      ('Più è meglio', 'Fabri Fibra', null, null),
      ('Hello, World', '', 1000, null),
    ]);
  });
}
