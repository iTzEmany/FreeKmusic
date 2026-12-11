import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/flow_taps.dart';

/// Flow 3 (F-732): add a song to a playlist: Libreria, Tutti i brani, ⋮, «Aggiungi a playlist…», the playlist.
/// Was 6 (the playlist then «Aggiungi a 1 playlist»); a single track is now added by one tap on the playlist (5).
/// With «Aggiungi a ultima» as first row of the menu it would be 4 (not built yet).
const _declaredTaps = 5;

void main() {
  testWidgets('add a song to a playlist takes $_declaredTaps taps', (tester) async {
    phoneView(tester);
    final h = await Harness.create(tester, tracks: 4);
    await tester.runAsync(() => h.db.into(h.db.playlists).insert(PlaylistsCompanion.insert(name: 'Rock', createdAt: 1)));
    await h.pump(tester, const AppShell());
    final taps = FlowTaps(tester);
    await taps.tap(find.text('Libreria'), until: find.text('Tutti i brani'));
    await taps.tap(find.text('Tutti i brani'), until: find.byType(AllTracksScreen));
    await taps.tap(find.byIcon(Icons.more_vert_rounded), until: find.text('Aggiungi a playlist…'));
    await taps.tap(find.text('Aggiungi a playlist…'), until: find.text('Rock'));
    await taps.tap(find.text('Rock'), untilGone: find.text('Cerca o crea una playlist'));
    final rows = await tester.runAsync(() => h.db.select(h.db.playlistTracks).get());
    expect(rows, hasLength(1));
    expect(taps.count, _declaredTaps);
    await h.dispose(tester);
  });
}
