import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/screens/playlists/playlists_screen.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  tearDown(() => debugIsDesktopOverride = null);

  Future<Harness> open(WidgetTester t) async {
    t.view.physicalSize = const Size(600, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 4);
    await t.runAsync(() async {
      await h.db.into(h.db.playlists).insert(PlaylistsCompanion.insert(name: 'Rock', createdAt: 1));
      await SmartPlaylistRepository(h.db, TrackRepository(h.db)).create(name: 'Via', rules: '', sort: SmartSort.title, limit: null);
    });
    await h.pump(t, const LibraryScreen());
    await _settle(t);
    await t.tap(find.text('Playlist'));
    await _settle(t);
    await t.pumpAndSettle();
    return h;
  }

  testWidgets('phone: long press and ⋮ on a playlist row of the Library open Rinomina / Elimina, normal and smart (R-307)', (t) async {
    debugIsDesktopOverride = false;
    final h = await open(t);
    for (final name in ['Rock', 'Via']) {
      await t.longPress(find.text(name));
      await t.pumpAndSettle();
      expect(find.text('Rinomina'), findsOneWidget, reason: name);
      expect(find.text('Elimina'), findsOneWidget, reason: name);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
    }
    await t.tap(find.descendant(of: find.byType(PlaylistsScreen), matching: find.byTooltip('Altre azioni')).first);
    await t.pumpAndSettle();
    expect(find.text('Rinomina'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('desktop: right click on a playlist row of the Library opens the pointer menu', (t) async {
    debugIsDesktopOverride = true;
    final h = await open(t);
    for (final name in ['Rock', 'Via']) {
      final g = await t.startGesture(t.getCenter(find.text(name)), kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
      await g.up();
      await t.pumpAndSettle();
      expect(find.text('Rinomina'), findsOneWidget, reason: name);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
    }
    await h.dispose(t);
  });
}
