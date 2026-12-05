import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/favorite_collections_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a tag edit that moves an album key moves its Offline `a:` mark too, once, without a duplicate (B5)', () async {
    SharedPreferences.setMockInitialValues({'offlinePlaylists': ['p:x', 'a:art|alb', 'a:art|new']});
    final store = await SettingsStore.open();
    final c = ProviderContainer(overrides: [settingsStoreProvider.overrideWithValue(store)]);
    addTearDown(c.dispose);
    expect(c.read(settingsProvider).offlinePlaylists, ['p:x', 'a:art|alb', 'a:art|new']);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/a', title: 'a', albumKey: 'art|new', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, album: const Value('x')));
    await FavoriteCollectionsRepository(db).followAlbumKey('stream|art|alb', 'art|new');
    expect(c.read(settingsProvider).offlinePlaylists, ['p:x', 'a:art|new']);
  });
}
