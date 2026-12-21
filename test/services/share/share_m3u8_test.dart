import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/sync/track_meta.dart';
import 'package:codecore/services/import/m3u_reader.dart';
import 'package:codecore/services/share/share_m3u8.dart';
import 'package:codecore/services/share/shared_m3u8_reader.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/temp_dir.dart';

Track _t(int i, {String title = 'T', String? artist = 'A'}) => Track(
  hiddenByFolder: false, excludeFromStats: false, saved: false, coverSource: 0, id: i, path: 'stream:youtube:dQw4w9WgXc$i',
  title: title, artist: artist, albumKey: 'k', durationMs: 1000, format: 'mp3', sizeBytes: 1,
  mtimeMs: 1, hasCover: false, isFavorite: false, enrichStatus: 0, userEdited: false, missing: false,
  ignored: false, kind: 2, addedAt: 1, playCount: 0,
);

List<String> _metaLines(String body) => body.split('\n').where((l) => l.startsWith('#FK-META:')).toList();

void main() {
  test('meta line sits between #EXTINF and the URL; the rest is byte-identical; hostile text stays on one line', () {
    final tracks = [_t(1, title: 'a\nb #c 😀', artist: 'X\r\nY')];
    final meta = TrackMeta.fromTrack(tracks[0].copyWith(lyricsPlain: const Value('l1\nl2 #x 😀')));
    final plain = shareM3u8Body('N', tracks);
    final body = shareM3u8Body('N', tracks, metas: {1: meta});
    expect(body.split('\n').where((l) => l.isNotEmpty).length, plain.split('\n').where((l) => l.isNotEmpty).length + 1);
    expect(body.replaceAll(RegExp(r'#FK-META:[^\n]*\n'), ''), plain);
    final lines = body.split('\n');
    final i = lines.indexWhere((l) => l.startsWith('#FK-META:'));
    expect(lines[i - 1], startsWith('#EXTINF:'));
    expect(lines[i + 1], startsWith('https://'));
    final json = jsonDecode(utf8.decode(base64Url.decode(lines[i].substring(9)))) as Map;
    expect(json['lyricsPlain'], 'l1\nl2 #x 😀');
    expect(readM3u('N.m3u8', body).rows.length, readM3u('N.m3u8', plain).rows.length);
  });

  test('external reader reads the same number of tracks', () {
    final tracks = [for (var i = 1; i <= 5; i++) _t(i)];
    final metas = {for (final t in tracks) t.id: TrackMeta.fromTrack(t)};
    expect(readM3u('N.m3u8', shareM3u8Body('N', tracks, metas: metas)).rows.length, 5);
  });

  test('6 MB cap: later tracks go without meta', () {
    // Each line stays under the reader's line cap, together they pass 6 MB.
    final big = 'x' * 90000;
    final tracks = [for (var i = 1; i <= 60; i++) _t(i)];
    final metas = {for (final t in tracks) t.id: TrackMeta(lyricsPlain: big)};
    final body = shareM3u8Body('N', tracks, metas: metas);
    final lines = _metaLines(body);
    expect(lines.isNotEmpty && lines.length < 60, isTrue);
    expect(lines.fold<int>(0, (s, l) => s + l.length + 1), lessThanOrEqualTo(kMaxShareMetaBytes));
    expect(RegExp('#EXTINF').allMatches(body).length, 60);
  });

  test('the whole file stays within the reader cap and is readable', () {
    final tracks = [for (var i = 1; i <= 4000; i++) _t(i, title: 'T' * 150)];
    final metas = {for (final t in tracks) t.id: TrackMeta(lyricsPlain: 'x' * 90000)};
    final body = shareM3u8Body('N', tracks, metas: metas);
    expect(utf8.encode(body).length, lessThanOrEqualTo(kMaxM3u8FileBytes));
    expect(_metaLines(body), isNotEmpty);
    expect(readSharedM3u8('N', body).rows.length, 4000);
  });

  group('writeShareM3u8', () {
    late Directory root;
    setUp(() => root = tempDir('m3u8_'));

    test('writes the whole file, no temp left', () async {
      final dir = Directory('${root.path}/s');
      final f = await writeShareM3u8(dir, 'Mix', [_t(1)], metas: {1: TrackMeta.fromTrack(_t(1))});
      expect(f.path, endsWith('Mix.m3u8'));
      expect(_metaLines(await f.readAsString()).length, 1);
      expect(dir.listSync().map((e) => p.basename(e.path)), ['Mix.m3u8']);
    });

    test('a failing rename leaves no file', () async {
      final dir = Directory('${root.path}/s');
      await expectLater(
        writeShareM3u8(dir, 'Mix', [_t(1)], rename: (tmp, to) => throw const FileSystemException('boom')),
        throwsA(isA<FileSystemException>()),
      );
      expect(dir.listSync(), isEmpty);
    });
  });
}
