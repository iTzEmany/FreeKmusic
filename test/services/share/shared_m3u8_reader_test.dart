import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/services/share/shared_m3u8_reader.dart';

String _b64(Object o) => base64Url.encode(utf8.encode(jsonEncode(o)));

void main() {
  const id = 'dQw4w9WgXcQ';
  const url = 'https://music.youtube.com/watch?v=$id';

  test('own format: name, rows, meta', () {
    final r = readSharedM3u8('file', '#EXTM3U\n#PLAYLIST:Mix\n#EXTINF:215,Ann - Song - Live\n#EXTALB:Al\n#FK-META:${_b64({'year': 1999})}\n$url\n'
        '#EXTINF:-1,Bob - Other\nhttps://music.youtube.com/search?q=Bob%20Other\n');
    expect(r.name, 'Mix');
    expect(r.rows.length, 2);
    expect(r.rows[0].videoId, id);
    expect(r.rows[0].artist, 'Ann');
    expect(r.rows[0].title, 'Song - Live');
    expect(r.rows[0].seconds, 215);
    expect(r.rows[0].meta?.year, 1999);
    expect(r.rows[1].videoId, isNull);
    expect(r.rows[1].query, 'Bob Other');
    expect(r.rows[1].seconds, isNull);
    expect(r.rows[1].meta, isNull);
  });

  test('FK-META accepts padded and unpadded base64url', () {
    final padded = _b64({'year': 2001, 'genre': 'Rock'});
    expect(padded.endsWith('='), isTrue);
    final unpadded = padded.replaceAll('=', '');
    for (final b in [padded, unpadded]) {
      final r = readSharedM3u8('f', '#EXTINF:1,A - B\n#FK-META:$b\n$url\n');
      expect(r.rows.single.meta?.year, 2001, reason: b);
    }
  });

  test('BOM and CRLF', () {
    final r = readSharedM3u8('f', '\uFEFF#EXTM3U\r\n#PLAYLIST:P\r\n#EXTINF:1,A - B\r\n$url\r\n');
    expect(r.name, 'P');
    expect(r.rows.single.videoId, id);
    expect(r.rows.single.title, 'B');
  });

  test('file://, ../ and other sites become search rows or are skipped', () {
    final r = readSharedM3u8('f', '#EXTINF:1,A - B\nfile:///etc/passwd\n#EXTINF:1,C - D\n../../x.mp3\n'
        '#EXTINF:1,E - F\nhttps://evil.example/a.mp3\n/etc/passwd\nfile:///x\n');
    expect(r.rows.map((e) => e.query), ['A B', 'C D', 'E F']);
    expect(r.rows.every((e) => e.videoId == null), isTrue);
  });

  test('bad FK-META gives a row without meta', () {
    final r = readSharedM3u8('f', '#EXTINF:1,A - B\n#FK-META:!!!\n$url\n#EXTINF:1,A - C\n#FK-META:${base64Url.encode(utf8.encode('{nope'))}\n$url\n'
        '#EXTINF:1,A - D\n#FK-META:${_b64([1])}\n$url\n#EXTINF:1,A - E\n#FK-META:${_b64({'lyricsPlain': 'x' * 200000})}\n$url\n');
    expect(r.rows.length, 4);
    expect(r.rows.every((e) => e.meta == null), isTrue);
  });

  test('plain m3u from another player; EXTINF without URL ignored', () {
    final r = readSharedM3u8('My list', '#EXTM3U\n#EXTINF:100,Only Title\n#EXTINF:5,A - B\n$url\n/music/a.mp3\n');
    expect(r.name, 'My list');
    expect(r.rows.length, 1);
    expect(r.rows.single.artist, 'A');
  });

  test('limits: 50,000 lines, 1 MB line, 5000 rows', () {
    final big = StringBuffer();
    for (var i = 0; i < 50000; i++) {
      big.write('#EXTINF:1,A - T$i\n$url\n');
    }
    expect(readSharedM3u8('f', big.toString()).rows.length, kMaxM3u8Rows);
    final r = readSharedM3u8('f', '#EXTINF:1,A - B\n${'x' * 1024 * 1024}\n#EXTINF:1,C - D\n$url\n');
    expect(r.rows.length, 1);
    expect(r.rows.single.title, 'D');
  });

  group('file entry', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('m3u8r'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('reads a file, name from file name', () async {
      final f = File('${dir.path}/Road trip.m3u8')..writeAsStringSync('#EXTINF:1,A - B\n$url\n');
      final r = await readSharedM3u8File(f.path);
      expect(r!.name, 'Road trip');
      expect(r.rows.length, 1);
    });

    test('over 8 MB is refused', () async {
      final f = File('${dir.path}/big.m3u8');
      final raf = f.openSync(mode: FileMode.write);
      raf.truncateSync(kMaxM3u8FileBytes + 1);
      raf.closeSync();
      expect(await readSharedM3u8File(f.path), isNull);
    });

    test('missing file gives null', () async {
      expect(await readSharedM3u8File('${dir.path}/none.m3u8'), isNull);
    });
  });
}
