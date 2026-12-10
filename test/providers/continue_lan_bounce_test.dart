import 'package:codecore/services/audio/play_queue.dart' show PlayRepeat;
import 'package:codecore/core/share/track_ref.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/player_streams.dart' show onlineEntriesProvider;
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/share/continue_snapshot.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a queue that arrived over LAN is described again whole, with its original references', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final online = OnlineEntries();
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      onlineEntriesProvider.overrideWithValue(online),
    ]);
    addTearDown(c.dispose);
    final refs = [
      for (var i = 0; i < 4; i++)
        TrackRef(title: 'T$i', artist: 'A', folder: '/music', relPath: 'a/$i.mp3', durationMs: 1000 + i, sha256: 'h$i'),
    ];
    final ids = [
      for (final r in refs)
        online.registerLan(LanSource(uri: Uri.parse('http://h:1/f'), title: r.title, artist: r.artist, durationMs: r.durationMs, ref: r)).value,
    ];
    final got = await c.read(continuePlayerProvider).refsOf(ids);
    expect(got.length, 4); // red before the fix: the LAN items had no reference and were dropped
    final snap = buildContinueSnapshot(
      ids: ids, index: 2, position: const Duration(seconds: 7), playing: true, userAhead: 0, shuffle: false,
      repeat: PlayRepeat.off, context: null, volume: 1, refOf: (id) => got[id], now: DateTime(2026),
    )!;
    expect(snap.tracks.length, 4);
    expect(snap.index, 2);
    expect(snap.positionMs, 7000);
    // A -> B -> A: what B sends back is what A sent.
    expect([for (final t in snap.tracks) t.toJson()], [for (final r in refs) r.toJson()]);
  });
}
