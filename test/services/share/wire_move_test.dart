// Wire fixtures of the v1.9.0 move («Trasloco», task 181.2): manifest, journal, /move/start answer and the
// MoveFailure.updateThisDevice refusal for a newer schema (move_client.dart start()).
import 'dart:convert';
import 'dart:io';

import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/move_client.dart';
import 'package:codecore/services/share/move_journal.dart';
import 'package:codecore/services/share/move_manifest.dart';
import 'package:flutter_test/flutter_test.dart';

const _dir = 'test/fixtures/wire/1.9.0/move';
String _read(String f) => File('$_dir/$f').readAsStringSync();

/// Answers /move/start with the 1.9.0 body; records the paths called.
class _Old extends LanClient {
  final calls = <String>[];

  @override
  Future<SecureReply> securePost(String host, int tlsPort, String path, Map<String, Object?> body,
      {String? pin, Duration? receiveTimeout}) async {
    calls.add(path);
    final json = path == '/move/start' ? jsonDecode(_read('start_response.json')) as Map<String, dynamic> : <String, dynamic>{'ok': true};
    return SecureReply(200, json, null);
  }
}

Future<MoveFailure?> _failure(Future<Object?> f) async {
  try {
    await f;
    return null;
  } on MoveException catch (e) {
    return e.failure;
  }
}

MoveClient _client(LanClient http) => MoveClient(Uri.parse('http://192.168.1.20:4567'), http, tlsPort: 4568, pin: 'AB');

void main() {
  test('the 1.9.0 manifest (schema 28, music and podcast files) is read and written back byte for byte', () {
    final m = MoveManifest.fromJson(jsonDecode(_read('manifest.json')))!;
    expect((m.schemaVersion, m.appVersion, m.flavor, m.playlists), (28, '1.9.0', 'full', 3));
    expect(m.folders, ['/test/music', '/test/podcasts']);
    expect([for (final f in m.files) (f.n, f.folder, f.relPath, f.podcast)], [
      (0, 0, 'Artist/Album/01 One.mp3', false),
      (1, 0, 'Single.flac', false),
      (2, 1, 'show/ep1.mp3', true),
    ]);
    expect(m.totalBytes, 59000000);
    expect(jsonEncode(m.toJson()), _read('manifest.json'));
  });

  test('a 1.9.0 manifest with a path that leaves its folder is refused as a whole', () {
    final j = jsonDecode(_read('manifest.json')) as Map<String, dynamic>;
    ((j['files'] as List).first as Map)['relPath'] = '../secret.mp3';
    expect(MoveManifest.fromJson(j), isNull);
  });

  test('the 1.9.0 journal is loaded (phase, peer, done and skipped entries) and saved back byte for byte', () async {
    final tmp = Directory.systemTemp.createTempSync('wire-move');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final file = File('${tmp.path}/journal.json')..writeAsStringSync(_read('journal.json'));
    final j = await MoveJournal.load(file);
    final m = MoveManifest.fromJson(jsonDecode(_read('manifest.json')))!;
    expect((j.phase, j.peerId, j.peerName, j.entries.length), ('copied', 'dev-test-a', 'Test Phone', 3));
    final one = j.entries[MoveJournal.keyOf(m, m.files[0])]!;
    expect((one.done, one.size, one.dest), (true, 4000000, '/new/music/Artist/Album/01 One.mp3'));
    expect(j.entries[MoveJournal.keyOf(m, m.files[1])]!.note, 'renamedExists');
    final skipped = j.entries[MoveJournal.keyOf(m, m.files[2])]!;
    expect((skipped.done, skipped.reason), (false, 'noSpace'));
    await j.save();
    expect(file.readAsStringSync(), _read('journal.json'));
  });

  test('the 1.9.0 /move/start answer: the same schema is accepted', () async {
    final http = _Old();
    final session = await _client(http).start(ownSchemaVersion: 28);
    expect((session.schemaVersion, session.appVersion, session.flavor, session.token.length), (28, '1.9.0', 'full', 48));
    expect(http.calls, ['/move/start']);
  });

  test('a device on an older schema than the 1.9.0 one is told to update, before any copy, and the move is ended', () async {
    final http = _Old();
    expect(await _failure(_client(http).start(ownSchemaVersion: 27)), MoveFailure.updateThisDevice);
    expect(http.calls, ['/move/start', '/move/end']);
  });
}
