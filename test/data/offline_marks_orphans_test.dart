import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Characterization (phase 181.5, F-1202): `offlinePlaylists` holds `p:<uuid>` and `s:<id>` marks that nothing removes with the playlist.
void main() {
  test('deleting a playlist or a smart playlist leaves its mark in offlinePlaylists', () async {
    // CHAR-DEFECT F-1202: flips on purpose in phase 190
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final playlists = PlaylistRepository(db);
    final id = await playlists.create('Mine');
    final uuid = (await playlists.uuidOf(id))!;
    final smart = SmartPlaylistRepository(db, TrackRepository(db));
    final sid = await smart.create(name: 'Rocky', rules: 'genere:Rock');

    SharedPreferences.setMockInitialValues({'offlinePlaylists': ['p:$uuid', 's:$sid', 'p:other-uuid']});
    final store = SettingsStore(await SharedPreferences.getInstance());

    await playlists.delete(id);
    await smart.delete(sid);

    expect(await playlists.idByUuid(uuid), isNull);
    expect(await smart.get(sid), isNull);
    expect(store.readSettings().offlinePlaylists, ['p:$uuid', 's:$sid', 'p:other-uuid'], reason: 'the deleted lists stay marked');
  });
}
