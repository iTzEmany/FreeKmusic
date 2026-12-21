import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/core/share/share_fragment.dart';

String _b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');
String _frag(String payload) => _b64(gzip.encode(utf8.encode(payload)));
List<SharedRow> _ids(int n) => [
  for (var i = 0; i < n; i++) SharedRow.id('abcdefgh${(i ~/ 10) % 10}_${i % 10}'),
];
List<String> _idStrs(int n) => [for (final r in _ids(n)) r.id!];

void main() {
  test('round trip for 1 and 50 tracks', () {
    for (final n in [1, kMaxSharedTracks]) {
      final f = SharedFragment(SharedKind.playlist, 'Mix', _ids(n));
      final d = decodeShareFragment(encodeShareFragment(f));
      expect(d.kind, SharedKind.playlist);
      expect(d.title, 'Mix');
      expect(d.rows, f.rows);
    }
  });

  test('51 tracks or none: error on encode', () {
    expect(
      () =>
          encodeShareFragment(SharedFragment(SharedKind.album, 'x', _ids(51))),
      throwsA(isA<ShareFragmentError>()),
    );
    expect(
      () =>
          encodeShareFragment(const SharedFragment(SharedKind.album, 'x', [])),
      throwsA(isA<ShareFragmentError>()),
    );
  });

  test('title: newlines become spaces, unicode kept, clipped at 120', () {
    final f = SharedFragment(SharedKind.track, 'a\nb\r\n日本語 🎵', _ids(1));
    expect(decodeShareFragment(encodeShareFragment(f)).title, 'a b  日本語 🎵');
    final long = SharedFragment(SharedKind.track, '🎵' * 200, _ids(1));
    expect(
      decodeShareFragment(encodeShareFragment(long)).title.runes.length,
      120,
    );
  });

  test('blank title is encoded as "Senza titolo"', () {
    for (final t in ['', '  \n ']) {
      final f = SharedFragment(SharedKind.track, t, _ids(1));
      expect(decodeShareFragment(encodeShareFragment(f)).title, 'Senza titolo');
    }
  });

  test('leading # is stripped', () {
    final e = encodeShareFragment(
      SharedFragment(SharedKind.track, 'a', _ids(1)),
    );
    expect(decodeShareFragment('#$e').title, 'a');
  });

  test('padding is tolerated and never emitted', () {
    final e = encodeShareFragment(
      SharedFragment(SharedKind.track, 'ab', _ids(1)),
    );
    expect(e.contains('='), isFalse);
    final padded = e.padRight(e.length + (4 - e.length % 4) % 4, '=');
    expect(decodeShareFragment(padded).title, 'ab');
  });

  test('length is about 12-13 chars per track at 50 tracks', () {
    final r = Random(
      7,
    ); // real ids are near-random, repetitive ones compress too well
    const a =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-';
    final ids = [
      for (var i = 0; i < 50; i++)
        String.fromCharCodes([
          for (var j = 0; j < 11; j++) a.codeUnitAt(r.nextInt(64)),
        ]),
    ];
    final e = encodeShareFragment(
      SharedFragment(SharedKind.playlist, 'M', [for (final i in ids) SharedRow.id(i)]),
    );
    expect(e.length / 50, inInclusiveRange(11, 14));
  });

  test('bad input gives ShareFragmentError', () {
    final good = encodeShareFragment(
      SharedFragment(SharedKind.track, 't', _ids(2)),
    );
    final bad = <String>[
      '',
      '***not base64***',
      good.substring(0, good.length ~/ 2),
      _b64(utf8.encode('plain text, not gzip')),
      _frag('FK3\nt\nT\nabcdefghijk'),
      _frag('FK1\nx\nT\nabcdefghijk'),
      _frag('FK1\nt\nT\nabcdefghij'),
      _frag('FK1\nt\nT\nabcdefghij!'),
      _frag('FK1\nt\nT\n'),
      _frag('FK1\nt\nT\n${_idStrs(51).join()}'),
      _frag('FK1\nt\nT'),
      _frag('FK1\nt\n\nabcdefghijk'),
      _frag('FK1\nt\n  \nabcdefghijk'),
      _frag('FK1\nt\n${'x' * 121}\nabcdefghijk'),
      _frag('FK1\nt\nT\nabcde\nfghijk'),
      _b64(gzip.encode(List.filled(10 * 1024 * 1024, 65))),
      _b64(gzip.encode([0xff, 0xfe, 0x0a, 0x0a, 0x0a])),
    ];
    for (final s in bad) {
      expect(
        () => decodeShareFragment(s),
        throwsA(isA<ShareFragmentError>()),
        reason: s.length > 40 ? s.substring(0, 40) : s,
      );
    }
  });

  test('a ~200 MB bomb is cut quickly', () {
    final bomb = _b64(gzip.encode(Uint8List(200 * 1024 * 1024)));
    final sw = Stopwatch()..start();
    expect(() => decodeShareFragment(bomb), throwsA(isA<ShareFragmentError>()));
    expect(sw.elapsed, lessThan(const Duration(seconds: 2)));
  });

  Matcher failsWith(String part) => throwsA(
    isA<ShareFragmentError>().having(
      (e) => e.message,
      'message',
      contains(part),
    ),
  );

  test('a truncated or extended gzip stream is rejected, however short the cut', () {
    final gz = gzip.encode(utf8.encode('FK1\np\nMix\n${_idStrs(30).join()}'));
    for (var cut = 1; cut <= 40; cut++) {
      expect(
        () => decodeShareFragment(_b64(gz.sublist(0, gz.length - cut))),
        throwsA(isA<ShareFragmentError>()),
        reason: 'cut $cut',
      );
    }
    for (final tail in [
      [0],
      [1, 2, 3],
      [0, 0, 0, 0],
    ]) {
      expect(
        () => decodeShareFragment(_b64([...gz, ...tail])),
        throwsA(isA<ShareFragmentError>()),
        reason: 'tail $tail',
      );
    }
  });

  test('zlib instead of gzip, and two gzip members, are rejected', () {
    final payload = utf8.encode('FK1\nt\nx\nabcdefghijk');
    expect(
      () => decodeShareFragment(_b64(zlib.encode(payload))),
      failsWith('gzip'),
    );
    final two = [
      ...gzip.encode(utf8.encode('FK1\nt\nx\n')),
      ...gzip.encode(utf8.encode('abcdefghijk')),
    ];
    expect(
      () => decodeShareFragment(_b64(two)),
      throwsA(isA<ShareFragmentError>()),
    );
  });

  test('anything after the base64url body is rejected', () {
    final e = encodeShareFragment(
      SharedFragment(SharedKind.track, 'a', _ids(1)),
    );
    for (final bad in ['$e!', '$e%3D', '$e?x=1', '$e x', '$e===', '##$e']) {
      expect(
        () => decodeShareFragment(bad),
        throwsA(isA<ShareFragmentError>()),
        reason: bad,
      );
    }
  });

  test('padding too short or too long is rejected, the exact one accepted', () {
    var checked = 0;
    for (final t in ['a', 'ab', 'abc', 'abcd']) {
      final e = encodeShareFragment(
        SharedFragment(SharedKind.track, t, _ids(1)),
      );
      final need = (4 - e.length % 4) % 4;
      if (need == 0) continue;
      checked++;
      expect(decodeShareFragment(e + '=' * need).title, t);
      for (final n in [need - 1, need + 1].where((n) => n > 0)) {
        expect(
          () => decodeShareFragment(e + '=' * n),
          throwsA(isA<ShareFragmentError>()),
          reason: '$t +$n',
        );
      }
    }
    expect(checked, greaterThan(0));
  });

  test('64 KB boundary: 65536 bytes reach the layout check, 65537 are too large', () {
    expect(
      () => decodeShareFragment(_b64(gzip.encode(List.filled(65536, 65)))),
      failsWith('layout'),
    );
    expect(
      () => decodeShareFragment(_b64(gzip.encode(List.filled(65537, 65)))),
      failsWith('too large'),
    );
  });

  test('layout: five lines, wrong kind code, a title of only U+0085', () {
    for (final p in [
      'FK1\nt\nT\nabcdefghijk\nabcdefghijk',
      'FK1\ntt\nT\nabcdefghijk',
      'FK1\nt \nT\nabcdefghijk',
      'FK1\nta\nT\nabcdefghijk',
      'FK1\nt\n\u0085\nabcdefghijk',
    ]) {
      expect(
        () => decodeShareFragment(_frag(p)),
        throwsA(isA<ShareFragmentError>()),
        reason: p,
      );
    }
  });

  test('encode rejects ids that are not 11 valid characters', () {
    for (final id in ['abcdefghij', 'abcdefghijkl', 'abcdefghij!']) {
      expect(
        () => encodeShareFragment(SharedFragment(SharedKind.track, 'x', [SharedRow.id(id)])),
        throwsA(isA<ShareFragmentError>()),
        reason: id,
      );
    }
  });

  test('FK2: ids and search rows mix and round trip; all-id rows still use FK1', () {
    const mixed = [SharedRow.id('dQw4w9WgXcQ'), SharedRow.search('Città', 'Canzone 日本語'), SharedRow.search('', 'Solo titolo')];
    final f = SharedFragment(SharedKind.playlist, 'Mix', mixed);
    expect(decodeShareFragment(encodeShareFragment(f)).rows, mixed);
    String payload(String frag) => utf8.decode(gzip.decode(base64Url.decode(base64Url.normalize(frag))));
    expect(payload(encodeShareFragment(f)), startsWith('FK2\n'));
    expect(payload(encodeShareFragment(SharedFragment(SharedKind.track, 'x', _ids(1)))), startsWith('FK1\n'));
  });

  test('a search row is clipped to 60 + 80 characters and tabs or newlines become spaces', () {
    final f = SharedFragment(SharedKind.track, 'x', [SharedRow.search('a\tb${'A' * 100}', 'T\n${'t' * 100}')]);
    final r = decodeShareFragment(encodeShareFragment(f)).rows.single;
    expect((r.artist!.runes.length, r.title!.runes.length), (60, 80));
    expect(r.artist, startsWith('a b'));
  });

  test('an emoji across the 60/80 cut is kept whole or dropped whole, never split', () {
    final f = SharedFragment(SharedKind.track, 'x', [SharedRow.search('${'a' * 59}🎵🎵', '${'b' * 79}🎵🎵')]);
    final r = decodeShareFragment(encodeShareFragment(f)).rows.single;
    expect(r.artist, '${'a' * 59}🎵');
    expect(r.title, '${'b' * 79}🎵');
  });

  test('FK2 rejects empty rows, long rows, a blank title, a bad id, too many rows', () {
    final bad = [
      'FK2\nt\nT\nabcdefghijk\n',
      'FK2\nt\nT\n\nabcdefghijk',
      'FK2\nt\nT\n~A\t${'x' * 81}',
      'FK2\nt\nT\n~${'A' * 61}\tx',
      'FK2\nt\nT\n~A\t ',
      'FK2\nt\nT\n~Ax',
      'FK2\nt\nT\nnot an id',
      'FK2\nt\nT\n${List.filled(51, '~A\tB').join('\n')}',
    ];
    for (final b in bad) {
      expect(() => decodeShareFragment(_frag(b)), throwsA(isA<ShareFragmentError>()), reason: b);
    }
  });

  test('a search row with no artist and no title round-trips as «Senza titolo»', () {
    final f = SharedFragment(SharedKind.track, 'x', const [SharedRow.search('A', '')]);
    expect(decodeShareFragment(encodeShareFragment(f)).rows.single, const SharedRow.search('A', untitledShare));
  });

  test('gzip with the right CRC and a wrong ISIZE is rejected', () {
    final raw = gzip.encode(utf8.encode('FK1\nt\nT\nabcdefghijk'));
    raw[raw.length - 4] ^= 1;
    expect(() => decodeShareFragment(_b64(raw)), throwsA(isA<ShareFragmentError>()));
  });

  test('shared vectors: positive decode, negative are rejected', () {
    final v = jsonDecode(
      File('test/services/share/fragment_vectors.json').readAsStringSync(),
    ) as List;
    expect(v, isNotEmpty);
    for (final e in v) {
      final f = e['fragment'] as String;
      if (e['error'] == true) {
        expect(
          () => decodeShareFragment(f),
          throwsA(isA<ShareFragmentError>()),
          reason: e['name'] as String,
        );
        continue;
      }
      final d = decodeShareFragment(f);
      expect(d.kind.code, e['kind']);
      expect(d.title, e['title']);
      expect(d.rows, [
        for (final r in (e['rows'] ?? e['ids']) as List)
          if (r is String) SharedRow.id(r) else _vectorRow(r as Map),
      ]);
    }
  });

  group('FK3', () {
    const id1 = 'dQw4w9WgXcQ', id2 = 'a-b_c1234Zz';
    String row(String id, String sec, String artist, String title) => [id, sec, artist, title].join('\t');
    String fk3(List<String> rows, {String head = 'FK3\np\nMix'}) => _frag('$head\n${rows.join('\n')}');
    SharedFragment frag(List<SharedRow> rows) => SharedFragment(SharedKind.playlist, 'Mix', rows);
    final rnd = Random(9);
    String word(int n) => String.fromCharCodes([for (var j = 0; j < n; j++) 97 + rnd.nextInt(26)]);

    test('round trip: metadata, unicode, empty metadata, seconds bounds', () {
      final rows = [
        const SharedRow.id(id1, artist: 'Città – 日本語', title: 'Canzone 🎵', seconds: 221),
        const SharedRow.id(id2, seconds: 0),
        const SharedRow.id('abcdefgh0_1', title: 'Solo titolo'),
        const SharedRow.search('Oasis', 'Wonderwall', seconds: 86400),
        const SharedRow.search('', 'Solo', seconds: null),
      ];
      expect(decodeShareFragment(encodeShareFragment(frag(rows))).rows, rows);
    });

    test('an emoji on the 60/80 cut stays whole; tabs and newlines in fields become spaces', () {
      final r = decodeShareFragment(encodeShareFragment(frag([SharedRow.id(id1, artist: '${'a' * 59}🎵🎵', title: '${'b' * 79}🎵🎵')]))).rows.single;
      expect(r.artist, '${'a' * 59}🎵');
      expect(r.title, '${'b' * 79}🎵');
      final s = decodeShareFragment(encodeShareFragment(frag([const SharedRow.id(id1, artist: 'a\tb', title: 'c\nd')]))).rows.single;
      expect((s.artist, s.title), ('a b', 'c d'));
    });

    test('out of range seconds are dropped on encode; no metadata at all stays FK1/FK2 byte for byte', () {
      const bad = SharedRow.id(id1, seconds: 86401);
      expect(encodeShareFragment(frag([bad])), encodeShareFragment(frag([const SharedRow.id(id1)])));
      expect(encodeShareFragment(frag([const SharedRow.id(id1), const SharedRow.id(id2)])), _frag('FK1\np\nMix\n$id1$id2'));
      expect(encodeShareFragment(frag([const SharedRow.id(id1), const SharedRow.search('A', 'B')])), _frag('FK2\np\nMix\n$id1\n~A\tB'));
      expect(encodeShareFragment(frag([const SharedRow.id(id1, artist: '   ', title: '')])), _frag('FK1\np\nMix\n$id1'));
    });

    test('a link with seconds only is FK3', () {
      final out = utf8.decode(gzip.decode(base64Url.decode(base64Url.normalize(encodeShareFragment(frag([const SharedRow.id(id1, seconds: 5)]))))));
      expect(out, 'FK3\np\nMix\n${row(id1, '5', '', '')}');
    });

    test('FK1 and FK2 payloads decode as before, rows without metadata', () {
      expect(decodeShareFragment(_frag('FK1\np\nMix\n$id1$id2')).rows, [const SharedRow.id(id1), const SharedRow.id(id2)]);
      expect(decodeShareFragment(_frag('FK2\np\nMix\n$id1\n~A\tB')).rows, [const SharedRow.id(id1), const SharedRow.search('A', 'B')]);
    });

    test('hostile payloads are all ShareFragmentError', () {
      final ok = row(id1, '1', 'a', 'b');
      final cases = <String, List<String>>{
        'extra field': ['$ok\tx'], 'trailing empty field': ['$ok\t'], 'three fields': ['$id1\t1\ta'], 'id only': [id1],
        '86401': [row(id1, '86401', '', '')], 'negative': [row(id1, '-1', '', '')], 'decimal': [row(id1, '1.5', '', '')], 'exp': [row(id1, '1e3', '', '')],
        'space': [row(id1, ' 1', '', '')], 'plus': [row(id1, '+1', '', '')], 'arabic digit': [row(id1, '٣', '', '')], '7 digits': [row(id1, '0000001', '', '')],
        'huge': [row(id1, '9' * 30, '', '')], 'short id': [row(id1.substring(1), '', '', '')], 'long id': [row('${id1}a', '', '', '')], 'empty id': [row('', '', '', '')],
        'artist 61': [row(id1, '', 'a' * 61, '')], 'title 81': [row(id1, '', '', 'b' * 81)], 'artist 61 emoji': [row(id1, '', '🎵' * 61, '')],
        'search no title': [row('~', '', 'A', '')], 'search blank title': [row('~', '', 'A', '  ')], 'search U+0085 title': [row('~', '', 'A', '\u0085')],
        'trailing newline': ['${row(id1, '', '', '')}\n'], 'empty row': [''], '51 rows': [for (var i = 0; i < 51; i++) row(id1, '', '', '')],
      };
      for (final e in cases.entries) {
        expect(() => decodeShareFragment(fk3(e.value)), throwsA(isA<ShareFragmentError>()), reason: e.key);
      }
      for (final head in ['FK3\nx\nMix', 'FK3\np\n ', 'FK3\np\n${'x' * 121}', 'FK4\np\nMix']) {
        expect(() => decodeShareFragment(fk3([ok], head: head)), throwsA(isA<ShareFragmentError>()), reason: head);
      }
      expect(() => decodeShareFragment(_frag('FK3\np\nMix')), throwsA(isA<ShareFragmentError>()));
    });

    test('64 KB: one byte over is refused, a payload of exactly 64 KB is read as far as its layout', () {
      const head = 'FK3\np\nMix\n';
      expect(() => decodeShareFragment(_frag(head + 'x' * (64 * 1024 - head.length + 1))), throwsA(isA<ShareFragmentError>()));
      expect(() => decodeShareFragment(_frag(head + 'x' * (64 * 1024 - head.length))), throwsA(isA<ShareFragmentError>()));
    });

    test('a gzip bomb is a ShareFragmentError', () {
      expect(() => decodeShareFragment(_frag('FK3\np\nMix\n${'\u0000' * (8 * 1024 * 1024)}')), throwsA(isA<ShareFragmentError>()));
    });

    test('maxLength: titles go first, last row to first, and it stops as soon as it fits', () {
      final rows = [for (var i = 0; i < 20; i++) SharedRow.id('abcdefgh0_${i % 10}', artist: word(30), title: word(40), seconds: 100 + i)];
      final full = encodeShareFragment(frag(rows));
      final max = full.length - 40;
      final out = encodeShareFragment(frag(rows), maxLength: max);
      expect(out.length, lessThanOrEqualTo(max));
      final d = decodeShareFragment(out).rows;
      // Titles were dropped from the end only; every artist and every length is still there.
      final lost = [for (var i = 0; i < d.length; i++) if (d[i].title == null) i];
      expect(lost, isNotEmpty);
      expect(lost, [for (var i = rows.length - lost.length; i < rows.length; i++) i]);
      expect(d.every((r) => r.artist != null && r.seconds != null), isTrue);
      for (final i in lost) {
        expect(d[i], SharedRow.id(rows[i].id!, artist: rows[i].artist, seconds: rows[i].seconds));
      }
      // Stopped as soon as it fits: keeping the last stripped row's title would not fit.
      final back = [for (var i = 0; i < d.length; i++) i == lost.first ? rows[i] : d[i]];
      expect(encodeShareFragment(frag(back)).length, greaterThan(max));
    });

    test('maxLength: titles, then artists, then seconds; search rows keep everything; a long link stays long when nothing is left', () {
      final rows = [for (var i = 0; i < 10; i++) SharedRow.id('abcdefgh0_$i', artist: word(30), title: word(40), seconds: 100 + i)];
      final noTitles = encodeShareFragment(frag([for (final r in rows) SharedRow.id(r.id!, artist: r.artist, seconds: r.seconds)]));
      final noArtists = encodeShareFragment(frag([for (final r in rows) SharedRow.id(r.id!, seconds: r.seconds)]));
      final ids = encodeShareFragment(frag([for (final r in rows) SharedRow.id(r.id!)]));
      final a = decodeShareFragment(encodeShareFragment(frag(rows), maxLength: noTitles.length)).rows;
      expect(a.every((r) => r.title == null && r.artist != null), isTrue);
      final b = decodeShareFragment(encodeShareFragment(frag(rows), maxLength: noArtists.length)).rows;
      expect(b.every((r) => r.title == null && r.artist == null && r.seconds != null), isTrue);
      expect(encodeShareFragment(frag(rows), maxLength: ids.length), ids);
      final mixed = [...rows, SharedRow.search(word(30), word(40), seconds: 7)];
      final m = decodeShareFragment(encodeShareFragment(frag(mixed), maxLength: 1)).rows;
      expect(m.last, SharedRow.search(mixed.last.artist!, mixed.last.title!));
      expect(m.first, SharedRow.id(rows.first.id!));
      expect(encodeShareFragment(frag(rows), maxLength: 1), ids);
    });

    test('maxLength: 50 rows of 3 long fields trim to a fit', () {
      final rows = [for (var i = 0; i < 50; i++) SharedRow.id('abcdefgh${i ~/ 10}_${i % 10}', artist: word(60), title: word(80), seconds: 200)];
      final out = encodeShareFragment(frag(rows), maxLength: 1980);
      final d = decodeShareFragment(out).rows;
      expect(d, hasLength(50));
      expect(out.length, lessThanOrEqualTo(1980));
      expect(d.every((r) => r.title == null && r.seconds == 200), isTrue);
      // The artists go from the last row: the ones kept are a leading run.
      final kept = d.takeWhile((r) => r.artist != null).length;
      expect(d.skip(kept).every((r) => r.artist == null), isTrue);
      expect(kept, lessThan(50));
    });

    test('maxLength: search rows give up their seconds, so a list that fitted FK2 still fits', () {
      final rows = [for (var i = 0; i < 20; i++) SharedRow.search('Artist $i', 'Title $i', seconds: 180 + i)];
      final fk2 = encodeShareFragment(frag([for (final r in rows) SharedRow.search(r.artist!, r.title!)]));
      expect(encodeShareFragment(frag(rows)).length, greaterThan(fk2.length));
      expect(encodeShareFragment(frag(rows), maxLength: fk2.length), fk2);
    });
  });
}

SharedRow _vectorRow(Map r) {
  if (r['id'] == null && !r.containsKey('seconds')) return SharedRow.search(r['artist'] as String, r['title'] as String);
  final artist = r['artist'] as String, title = r['title'] as String, seconds = r['seconds'] as int?;
  if (r['id'] == null) return SharedRow.search(artist, title, seconds: seconds);
  return SharedRow.id(r['id'] as String, artist: artist.isEmpty ? null : artist, title: title.isEmpty ? null : title, seconds: seconds);
}
