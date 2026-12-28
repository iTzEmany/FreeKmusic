import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/ui/screens/library/favorites_screen.dart';
import 'package:codecore/ui/screens/smart/smart_playlist_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/row_playback.dart';

void main() {
  testWidgets('favourites page: a row tap plays the shown list from that row', (tester) async {
    phoneView(tester);
    final h = await Harness.create(tester, tracks: 4);
    await tester.runAsync(() async {
      for (final t in await h.db.select(h.db.tracks).get()) {
        if (t.title != 'Song 0') await h.db.update(h.db.tracks).replace(t.copyWith(isFavorite: true));
      }
    });
    await h.pump(tester, const FavoritesScreen());
    await settle(tester);
    final shown = shownSongs();
    expect(shown.toSet(), {'Song 1', 'Song 2', 'Song 3'});
    for (final i in [1, 2]) {
      await tapAndExpect(tester, h, shown, i);
    }
    await h.dispose(tester);
  });

  testWidgets('smart playlist page: a row tap plays the shown list from that row', (tester) async {
    phoneView(tester);
    final h = await Harness.create(tester, tracks: 6);
    final id = (await tester.runAsync(
      () => SmartPlaylistRepository(h.db, TrackRepository(h.db)).create(name: 'Zero', rules: 'album:"Album 0"'),
    ))!;
    await h.pump(tester, SmartPlaylistScreen(id: id));
    await settle(tester);
    final shown = shownSongs();
    expect(shown.toSet(), {'Song 0', 'Song 2', 'Song 4'});
    for (final i in [1, 2]) {
      await tapAndExpect(tester, h, shown, i);
    }
    await h.dispose(tester);
  });
}
