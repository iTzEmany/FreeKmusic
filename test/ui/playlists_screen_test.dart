import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import 'package:codecore/ui/screens/playlists/playlists_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets(
    'the Playlist page lists a playlist, opens it on tap and has no floating buttons',
    (tester) async {
      final h = await Harness.create(tester);
      await tester.runAsync(
        () => h.db
            .into(h.db.playlists)
            .insert(PlaylistsCompanion.insert(name: 'Rock', createdAt: 1)),
      );
      await h.pump(tester, const PlaylistsScreen());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Rock'), findsOneWidget);
      expect(find.text('Playlist di 0 brani'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      await tester.tap(find.text('Rock'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaylistDetailScreen), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'a playlist with a blank name shows «Playlist» in the list and on its page',
    (tester) async {
      final h = await Harness.create(tester);
      await tester.runAsync(
        () => h.db
            .into(h.db.playlists)
            .insert(PlaylistsCompanion.insert(name: '  ', createdAt: 1)),
      );
      await h.pump(tester, const PlaylistsScreen());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final row = find.descendant(of: find.byType(CustomScrollView), matching: find.text('Playlist'));
      expect(row, findsOneWidget);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(PlaylistDetailScreen), findsOneWidget);
      expect(find.text('Playlist'), findsWidgets);
      await h.dispose(tester);
    },
  );

  Future<Harness> twoKinds(WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await tester.runAsync(() async {
      await h.db.into(h.db.playlists).insert(PlaylistsCompanion.insert(name: 'Rock', createdAt: 1));
      await SmartPlaylistRepository(h.db, TrackRepository(h.db)).create(name: 'Via', rules: '', sort: SmartSort.title, limit: null);
    });
    await h.pump(tester, const PlaylistsScreen());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 300));
    return h;
  }

  testWidgets('phone: long press and ⋮ open the sheet with Rinomina and a red Elimina, for both kinds (R-307, R-309)', (tester) async {
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await twoKinds(tester);
    for (final name in ['Rock', 'Via']) {
      await tester.longPress(find.text(name));
      await tester.pumpAndSettle();
      expect(find.text('Rinomina'), findsOneWidget);
      final del = tester.widget<Text>(find.text('Elimina'));
      expect(del.style?.color ?? tester.widget<Icon>(find.byIcon(Icons.delete_outline_rounded)).color, isNotNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Altre azioni').first);
    await tester.pumpAndSettle();
    expect(find.text('Rinomina'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('desktop: right click opens the pointer menu with Rinomina and Elimina, for both kinds', (tester) async {
    debugIsDesktopOverride = true;
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await twoKinds(tester);
    for (final name in ['Rock', 'Via']) {
      final g = await tester.startGesture(tester.getCenter(find.text(name)), kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
      await g.up();
      await tester.pumpAndSettle();
      expect(find.text('Rinomina'), findsOneWidget);
      expect(find.text('Elimina'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }
    await h.dispose(tester);
  });

  testWidgets('Rinomina saves the new name in the list; a blank name is not saved (R-308)', (tester) async {
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await twoKinds(tester);
    Future<void> rename(String from, String to) async {
      await tester.longPress(find.text(from));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rinomina'));
      await tester.pumpAndSettle();
      await tester.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), to);
      await tester.tap(find.widgetWithText(FilledButton, 'Salva'));
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 300));
    }

    await rename('Rock', 'Metal');
    expect(find.text('Metal'), findsOneWidget);
    await rename('Via', 'Strada');
    expect(find.text('Strada'), findsOneWidget);
    // Blank: the dialog stays open and the name is unchanged.
    await tester.longPress(find.text('Metal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rinomina'));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), '   ');
    await tester.tap(find.widgetWithText(FilledButton, 'Salva'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(find.text('Metal'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('Elimina from the list menu: no dialog, row gone, «Annulla» in the snackbar', (tester) async {
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await twoKinds(tester);
    await tester.longPress(find.text('Rock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elimina'));
    // The snackbar counts down for 10 s: pumpAndSettle would run it out.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Rock'), findsNothing);
    expect(find.text('Playlist eliminata'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Rock'), findsOneWidget);
    await h.dispose(tester);
  });
}
