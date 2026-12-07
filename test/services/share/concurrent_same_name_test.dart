import 'dart:io';

import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/lan_server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// F-102: two receptions of the same final name used to share one `<name>.part` and corrupt each other.
void main() {
  late Directory tmp;
  late LanServer server;
  late ShareInfo info;

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('same_name');
    // Two different songs with the same «Artist - Title» (so the same final name), different bytes.
    final entries = <ShareEntry>[];
    for (var i = 1; i <= 2; i++) {
      final f = File(p.join(tmp.path, 'src$i.mp3'))..writeAsBytesSync(List.filled(200000, i));
      entries.add(ShareEntry(
          id: i, path: f.path, title: 'Song', artist: 'Band', album: 'A', sizeBytes: 200000, durationMs: 1000, ext: 'mp3'));
    }
    server = LanServer();
    info = await server.start(entries: entries, host: '127.0.0.1', deviceName: 'PC');
  });
  tearDown(() async {
    await server.stop();
    tmp.deleteSync(recursive: true);
  });

  test('two concurrent receptions of the same name end as two intact files', () async {
    final c = LanClient();
    final list = await c.manifest('127.0.0.1', info.port, info.pin);
    final out = Directory(p.join(tmp.path, 'out'));
    final paths = await Future.wait([
      for (final t in list)
        c.download('127.0.0.1', info.port, info.pin, t, out).fold<String?>(null, (a, e) => e.path ?? a),
    ]);
    expect(paths.toSet().length, 2, reason: 'each job gets its own final name');
    expect(paths.map((f) => p.basename(f!)).toSet(), {'Band - Song.mp3', 'Band - Song (2).mp3'});
    final fills = [for (final f in paths) File(f!).readAsBytesSync().toSet().single];
    expect(fills..sort(), [1, 2]);
    expect(File(paths[0]!).lengthSync(), 200000);
    expect(File(paths[1]!).lengthSync(), 200000);
    expect(out.listSync().where((f) => f.path.endsWith('.part')), isEmpty);
  });
}
