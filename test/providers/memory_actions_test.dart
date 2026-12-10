import 'dart:io';

import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/memory_providers.dart';
import 'package:codecore/providers/player_streams.dart' show currentTrackProvider;
import 'package:codecore/providers/stream_providers.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/covers/cover_store.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/stream/stream_cache.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/fake_stream_preparer.dart';

class _RecordingCache extends StreamCache {
  _RecordingCache() : super(Directory.systemTemp);
  Set<String>? kept;
  @override
  Future<void> clear({Set<String> keep = const {}}) async => kept = keep;
}

class _Queued extends FakeStreamPreparer {
  _Queued(AppDatabase db, this.keys) : super(StreamRowRepository(db), Directory.systemTemp);
  final Set<String> keys;
  @override
  Set<String> get queuedKeys => keys;
}

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('clearStreaming keeps the playing stream track and the queue', () async {
    const r = YtResult(id: 'v1', title: 'T', channel: 'C', duration: Duration(seconds: 9));
    final online = OnlineEntries();
    final track = online.trackOf(online.register(r))!.copyWith(path: 'stream:youtube:now#cc-ep=3');
    final cache = _RecordingCache();
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      streamCacheProvider.overrideWithValue(cache),
      streamPreparerProvider.overrideWithValue(_Queued(db, {'youtube:queued'})),
      currentTrackProvider.overrideWith((ref) => Stream.value(track)),
    ]);
    addTearDown(c.dispose);
    c.listen(currentTrackProvider, (_, _) {}); // keeps the stream alive
    await c.read(currentTrackProvider.future);

    await c.read(memoryActionsProvider).clearStreaming();

    expect(cache.kept, {'youtube:now', 'youtube:queued'});
  });

  test('clearCovers empties the cover cache and does not rescan (D-918)', () async {
    final tmp = Directory.systemTemp.createTempSync('mact');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final store = CoverStore(Directory(p.join(tmp.path, 'covers')));
    final key = (await store.saveFromBytes('alb', [1, 2, 3], 'image/jpeg'))!;
    var scans = 0;
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      coverStoreProvider.overrideWithValue(store),
      libraryScannerProvider.overrideWith((ref) {
        scans++;
        throw StateError('no rescan');
      }),
    ]);
    addTearDown(c.dispose);

    await c.read(memoryActionsProvider).clearCovers();

    expect(store.fileFor(key), isNull);
    expect(scans, 0);
  });
}
