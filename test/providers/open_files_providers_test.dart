import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_kinds.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/open_files_providers.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show PlayContext;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/temp_dir.dart';
import '../support/wait_until.dart';

class _Player implements PlayerController {
  final played = <List<Track>>[];

  @override
  Future<void> playFromList(List<Track> snapshot, int index, {PlayContext? context, Object? listKey}) async =>
      played.add(snapshot);

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

void main() {
  late AppDatabase db;
  late ProviderContainer c;
  late _Player player;
  late List<List<String>> outside;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    player = _Player();
    c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db), playerControllerProvider.overrideWithValue(player)]);
    outside = [];
    c.listen(openOutsideProvider, (_, now) => now.whenData(outside.add));
  });
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  test('a file opened from outside the library plays through a hidden kind-1 row and is offered to the library', () async {
    final file = File(p.join(tempDir().path, 'song.mp3'))..writeAsBytesSync([0, 1, 2]);

    await c.read(openFilesProvider).handle([file.path]);
    await waitUntil(() => outside.isNotEmpty, reason: 'offered to the library');

    final rows = await db.select(db.tracks).get();
    expect(rows.single.path, file.path);
    expect(rows.single.kind, kEpisodeKind);
    expect(player.played.single.single.path, file.path);
    expect(outside, [[file.path]]);
  });

  test('a path that does not exist or is not audio is ignored: nothing plays, nothing is written', () async {
    final dir = tempDir();
    final notAudio = File(p.join(dir.path, 'notes.txt'))..writeAsStringSync('x');

    await c.read(openFilesProvider).handle([p.join(dir.path, 'gone.mp3'), notAudio.path]);

    expect(player.played, isEmpty);
    expect(await db.select(db.tracks).get(), isEmpty);
    expect(outside, isEmpty);
  });
}
