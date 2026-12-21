import 'dart:convert';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/sync/track_meta.dart';
import 'package:codecore/services/share/share_m3u8.dart';
import 'package:codecore/services/share/shared_m3u8_reader.dart';
import 'package:flutter_test/flutter_test.dart';

Track _t(int i, {String title = 'T', String? artist = 'A', String path = ''}) => Track(
  hiddenByFolder: false, excludeFromStats: false, saved: false, coverSource: 0, id: i,
  path: path.isEmpty ? 'stream:youtube:dQw4w9WgXc$i' : path,
  title: title, artist: artist, albumKey: 'k', durationMs: 215000, format: 'mp3', sizeBytes: 1,
  mtimeMs: 1, hasCover: false, isFavorite: false, enrichStatus: 0, userEdited: false, missing: false,
  ignored: false, kind: 2, addedAt: 1, playCount: 0,
);

void main() {
  test('writer then reader give the same rows and metas', () {
    final tracks = [
      _t(1, title: 'Sera sul molo', artist: 'Marea Alta'),
      _t(2, title: 'a\nb #c 😀', artist: 'X\r\nY', path: '/local/song.mp3'), // no id: a search row
    ];
    final metas = {
      1: const TrackMeta(year: 2020, genre: 'Pop', album: 'Alb', lyricsPlain: 'l1\nl2 #x 😀', lyricsSynced: '[00:01.00]hi', curiosities: 'trivia'),
      2: const TrackMeta(album: 'Solo'),
    };
    final r = readSharedM3u8('fallback', shareM3u8Body('Serate', tracks, metas: metas));
    expect(r.name, 'Serate');
    expect(r.rows.length, 2);
    expect(r.rows[0].videoId, 'dQw4w9WgXc1');
    expect([r.rows[0].title, r.rows[0].artist, r.rows[0].seconds], ['Sera sul molo', 'Marea Alta', 215]);
    expect(r.rows[1].videoId, isNull);
    expect(r.rows[1].query, isNotNull);
    for (var i = 0; i < 2; i++) {
      expect(jsonEncode(r.rows[i].meta!.toJson()), jsonEncode(metas[i + 1]!.toJson()));
    }
  });
}
