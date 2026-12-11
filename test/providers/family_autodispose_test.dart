import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:drift/native.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The family providers outlive their last listener by 30 s (back-navigation
  // shows the cached rows), then they go.
  void cacheCase(String name, StreamProvider<Object?> p) {
    test('$name: alive at 29 s, gone at 31 s after the last listener', () {
      fakeAsync((async) {
        final db = AppDatabase(NativeDatabase.memory());
        final c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
        final sub = c.listen(p, (_, _) {});
        async.flushMicrotasks();
        sub.close();
        async.elapse(const Duration(seconds: 29));
        // ignore: deprecated_member_use
        expect(c.exists(p), isTrue);
        async.elapse(const Duration(seconds: 2));
        // ignore: deprecated_member_use
        expect(c.exists(p), isFalse);
        c.dispose();
        async.flushMicrotasks();
      });
    });
  }

  cacheCase('albumTracksProvider', albumTracksProvider('k'));
  cacheCase('podcastEpisodesProvider', podcastEpisodesProvider(1));
}
