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

  @override
  Future<Map<int, SongSound>> allSounds() {
    reads++;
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
}
