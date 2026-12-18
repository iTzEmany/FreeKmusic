import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

void main() {
  Future<void> open(WidgetTester t, {required bool shazam}) async {
    t.view.physicalSize = const Size(600, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 2);
    final id = await t.runAsync(() async {
      final repo = PlaylistRepository(h.db);
      final id = await repo.create(shazam ? 'Da Shazam' : 'Notte');
      await repo.addStreamTracks(id, [1, 2]);
      return id;
    });
    await h.store.writeShazamPlaylistUuid('uuid-shazam');
    await h.pump(
      t,
      PlaylistDetailScreen(
          playlist: Playlist(id: id!, name: 'x', uuid: shazam ? 'uuid-shazam' : 'uuid-other', createdAt: 0, updatedAt: 0)),
    );
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 300));
    final note = find.textContaining('Non c’è un collegamento automatico');
    expect(note, shazam ? findsOneWidget : findsNothing);
    await h.dispose(t);
  }

  testWidgets('the Shazam playlist explains how it fills', (t) => open(t, shazam: true));
  testWidgets('another playlist has no note', (t) => open(t, shazam: false));
}
