// Wire fixtures of «Continua qui» (task 181.2): ContinueSnapshot with and without lan.servable, TrackRef, /continue/* bodies.
// state_no_lan / state_lan / take_request / now come from the v1.9.0 code; state_lan_servable.json is hand-written
// (the `servable` runs arrived after 1.9.0, D-849).
import 'dart:convert';
import 'dart:io';

import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/share/continue_routes.dart' show ContinueNow;
import 'package:codecore/services/share/continue_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

String _read(String p) => File('test/fixtures/wire/1.9.0/continue/$p').readAsStringSync();

// The moment the 1.9.0 snapshots were written at (their `ageMs` counts back from it).
final _now = DateTime.fromMillisecondsSinceEpoch(1700000000000, isUtc: true);

ContinueSnapshot _parse(String f) => ContinueSnapshot.fromJson((jsonDecode(_read(f)) as Map)['snapshot'], now: _now)!;

void main() {
  test('1.9.0 snapshot without lan: every field is read and the same bytes are written back', () {
    final s = _parse('state_no_lan.json');
    expect(s.tracks.map((t) => t.title), ['One', 'Two (outside every folder)', 'Saved Stream']);
    expect((s.index, s.positionMs, s.playing, s.userAhead, s.shuffle, s.repeat), (1, 65000, true, 1, true, PlayRepeat.all));
    expect((s.contextKind, s.contextName, s.volume, s.lan), (2, 'Test Playlist', 0.75, null));
    expect(s.readAtMs, _now.millisecondsSinceEpoch - 2500);
    expect(s.tracks.last.streamKey, 'youtube:dQw4w9WgXcQ');
    expect(jsonEncode({'snapshot': s.toJson(now: _now)}), _read('state_no_lan.json'));
  });

  test('1.9.0 snapshot with lan (no servable): servable is unknown, bytes identical on write', () {
    final s = _parse('state_lan.json');
    expect((s.lan!.port, s.lan!.lease), (4567, '0123456789abcdef'));
    expect(s.lan!.servable, isNull);
    expect(s.lan!.uriOf('192.168.1.20', 2).toString(), 'http://192.168.1.20:4567/continue/0123456789abcdef/file/2');
    expect(jsonEncode({'snapshot': s.toJson(now: _now)}), _read('state_lan.json'));
    expect(_read('take_request.json'), _read('state_lan.json'), reason: 'POST /continue/take carries the same snapshot');
  });

  test('a snapshot with lan.servable (runs [start, length]) is read to indices and written back as runs', () {
    final s = _parse('state_lan_servable.json');
    expect(s.lan!.servable, [0, 2]);
    expect(jsonEncode({'snapshot': s.toJson(now: _now)}), _read('state_lan_servable.json'));
  });

  test('a servable that does not fit the queue is ignored, the lan stays', () {
    final j = jsonDecode(_read('state_lan_servable.json')) as Map<String, dynamic>;
    for (final bad in <List<Object>>[
      [0, 9],
      [2, 1, 0, 1],
      [0, 0],
      [0],
      ['a', 1],
    ]) {
      ((j['snapshot'] as Map)['lan'] as Map)['servable'] = bad;
      final s = ContinueSnapshot.fromJson(j['snapshot'], now: _now)!;
      expect(s.lan!.servable, isNull, reason: '$bad');
    }
  });

  test('«nothing plays»: {"snapshot": null}; /now and the ok answers keep their keys', () {
    expect((jsonDecode(_read('state_none.json')) as Map)['snapshot'], isNull);
    expect(ContinueSnapshot.fromJson(null), isNull);
    final n = ContinueNow.fromJson((jsonDecode(_read('now.json')) as Map)['now'])!;
    expect((n.playing, n.title, n.artist, n.key), (true, 'Two', 'Test Artist', 'two|test artist'));
    expect(jsonEncode({'now': n.toJson()}), _read('now.json'));
    expect(_read('ok.json'), '{"ok":true}');
  });

  test('a malformed lease makes the whole snapshot unusable (nothing is fetched from a guess)', () {
    final j = jsonDecode(_read('state_lan.json')) as Map<String, dynamic>;
    ((j['snapshot'] as Map)['lan'] as Map)['lease'] = '../etc';
    expect(ContinueSnapshot.fromJson(j['snapshot']), isNull);
  });
}
