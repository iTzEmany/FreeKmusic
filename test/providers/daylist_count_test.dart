import 'dart:async';

import 'package:codecore/core/daylist/daylist_filters.dart';
import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/providers/daylist_count_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/traits_providers.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Traits extends TrackTraitsRepository {
  _Traits(super.db);
  var reads = 0;
  Completer<void>? hold;

  @override
  Future<Map<int, SongSound>> allSounds() async {
    reads++;
    await hold?.future;
    return super.allSounds();
  }
}

const _all = DaylistSlot(startHour: 0, enabled: true, sharePercent: 0);

void main() {
  test('a slot change recounts from memory; a burst of writes reads once', () {
    fakeAsync((time) {
      final db = AppDatabase(NativeDatabase.memory());
      final traits = _Traits(db);
      var n = 0;
      void add(int year) {
        final i = n++;
        db.into(db.tracks).insert(
              TracksCompanion.insert(
                path: '/m/$i.mp3',
                title: 't$i',
                albumKey: 'k',
                format: 'mp3',
                sizeBytes: 1,
                mtimeMs: 1,
                addedAt: 1,
                year: Value(year),
                genre: const Value('Rock'),
              ),
            );
        time.flushMicrotasks();
      }

      add(1974);
      add(1988);
      final c = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db), trackTraitsRepositoryProvider.overrideWithValue(traits)],
      );
      final seventies = _all.copyWith(filters: const DaylistFilters(decades: {1970}));
      final sub = c.listen(daylistCountProvider(_all), (_, _) {});
      time.flushMicrotasks();
      expect(sub.read().value!.count.suitable, 2);
      expect(c.read(daylistCountLibraryProvider).value!.decades, [1970, 1980]);

      final other = c.listen(daylistCountProvider(seventies), (_, _) {});
      // At once: no microtask runs in between.
      expect(other.read().value!.count.suitable, 1);
      expect(traits.reads, 1);

      add(1975);
      add(1976);
      add(1977);
      expect(traits.reads, 1);
      time.elapse(c.read(daylistCountSettleProvider));
      expect(traits.reads, 2);
      expect(other.read().value!.count.suitable, 4);
      time.elapse(const Duration(minutes: 1));
      expect(traits.reads, 2);

      c.dispose();
      db.close();
      time.flushTimers();
    });
  });

  test('writes of the measures refresh the count while they keep coming; reads never queue up', () {
    fakeAsync((time) {
      final db = AppDatabase(NativeDatabase.memory());
      final traits = _Traits(db);
      for (var i = 0; i < 20; i++) {
        db.into(db.tracks).insert(
              TracksCompanion.insert(
                path: '/m/$i.mp3',
                title: 't$i',
                albumKey: 'k',
                format: 'mp3',
                sizeBytes: 1,
                mtimeMs: 1,
                addedAt: 1,
              ),
            );
      }
      time.flushMicrotasks();
      final c = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db), trackTraitsRepositoryProvider.overrideWithValue(traits)],
      );
      final slow = _all.copyWith(filters: const DaylistFilters(bpmMax: 90));
      final sub = c.listen(daylistCountProvider(slow), (_, _) {});
      time.flushMicrotasks();
      expect(sub.read().value!.count.suitable, 0);
      final settle = c.read(daylistCountSettleProvider);
      final step = settle ~/ 3;
      void measure(int id) {
        unawaited(db.into(db.trackTraitsTable).insert(TrackTraitsTableCompanion.insert(trackId: Value(id), bpm: const Value(80))));
        time.flushMicrotasks();
      }

      // One write every third of the settle time, for three times it.
      for (var id = 1; id <= 9; id++) {
        measure(id);
        time.elapse(step);
      }
      expect(sub.read().value!.count.suitable, greaterThanOrEqualTo(6));

      // A read that does not end: the writes of that time ask for one more, not one each.
      time.elapse(settle);
      final before = traits.reads;
      traits.hold = Completer<void>();
      for (var id = 10; id <= 18; id++) {
        measure(id);
        time.elapse(settle);
      }
      expect(traits.reads, before + 1);
      traits.hold!.complete();
      traits.hold = null;
      time.flushMicrotasks();
      time.elapse(settle);
      expect(traits.reads, before + 2);
      expect(sub.read().value!.count.suitable, 18);

      c.dispose();
      db.close();
      time.flushTimers();
    });
  });

  test('a large library is prepared in a worker isolate', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customStatement(
      'WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 5000) '
      'INSERT INTO tracks (path, title, album_key, format, size_bytes, mtime_ms, added_at) '
      "SELECT '/m/' || i, 't' || i, 'k', 'mp3', 1, 1, 1 FROM n",
    );
    final c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
    addTearDown(c.dispose);
    final sub = c.listen(daylistCountLibraryProvider, (_, _) {});
    addTearDown(sub.close);
    expect((await c.read(daylistCountLibraryProvider.future)).songs, hasLength(5000));
  });
}
