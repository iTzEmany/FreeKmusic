import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/settings/json_file_store.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/selection_providers.dart';
import 'package:codecore/providers/ui_providers.dart' show reloadRequestProvider, searchControllerProvider;
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/shell/desktop_sidebar.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind, kBackMouseButton, kForwardMouseButton, kSecondaryButton;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';

import 'support/app_driver.dart';

/// The desktop app as a whole on Linux: sidebar, scan, play, context menu,
/// multi-select, shortcuts, resize. Any exception (layout overflow included)
/// fails the test.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('desktop flow: sidebar, scan, play, menu, selection, shortcuts, resize', (tester) async {
    debugIsDesktopOverride = true;
    addTearDown(() => debugIsDesktopOverride = null);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);

    final app = await AppUnderTest.create(seconds: 20);
    await tester.runAsync(() async {});
    await app.launch(tester);
    final l = AppLocalizations.of(tester.element(find.byType(DesktopSidebar)));
    final c = app.container(tester);

    Future<void> press(LogicalKeyboardKey key, {bool ctrl = false, bool alt = false}) async {
      if (ctrl) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      if (alt) await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(key);
      if (alt) await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      if (ctrl) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(tester, by: const Duration(milliseconds: 300));
    }

    // Every entry of the sidebar, then back to the library.
    for (final label in [l.navHome, l.navSearch, l.navSettings, l.yourLibrary]) {
      await tester.tap(find.descendant(of: find.byType(DesktopSidebar), matching: find.text(label)));
      await settle(tester);
    }

    // Scan: the folder's files appear in «Tutti i brani».
    await tester.runAsync(() => app.addMusicFolder(tester));
    await settle(tester);
    await tester.tap(find.text(l.allTracks));
    await waitFor(tester, () => find.byType(TrackRow).evaluate().length == AppUnderTest.names.length,
        within: const Duration(seconds: 10), reason: 'the scanned tracks are listed');

    // Play the first row: the bar shows its title and the pause button.
    await app.handler.setVolume(0.05);
    await tester.tap(find.byType(TrackRow).first);
    await waitFor(tester, () => app.handler.isPlaying, within: const Duration(seconds: 10), reason: 'playing');
    await settle(tester);
    final title = app.handler.currentTrack!.title;
    expect(find.text(title), findsWidgets);
    expect(find.byIcon(Icons.pause_rounded), findsWidgets);

    // Space pauses, then plays.
    await settle(tester);
    await press(LogicalKeyboardKey.space);
    await waitFor(tester, () => !app.handler.isPlaying, reason: 'Space pauses');
    expect(find.byIcon(Icons.play_arrow_rounded), findsWidgets);
    await press(LogicalKeyboardKey.space);
    await waitFor(tester, () => app.handler.isPlaying, reason: 'Space plays');

    // Ctrl+Right / Ctrl+Left change the track.
    final first = app.handler.currentTrack!.id;
    await press(LogicalKeyboardKey.arrowRight, ctrl: true);
    await waitFor(tester, () => app.handler.currentTrack?.id != first, reason: 'Ctrl+Right is next');
    // Previous restarts the track when it is past 3 s: keep the position at zero on a slow runner.
    await tester.runAsync(() => app.handler.seek(Duration.zero));
    await press(LogicalKeyboardKey.arrowLeft, ctrl: true);
    await waitFor(tester, () => app.handler.currentTrack?.id == first, reason: 'Ctrl+Left is previous');

    // Right click opens the track menu, Esc closes it.
    final barriers = find.byType(ModalBarrier).evaluate().length;
    await tester.tap(find.byType(TrackRow).at(1), buttons: kSecondaryButton);
    await settle(tester);
    await waitFor(tester, () => find.text(l.addToQueue).evaluate().length == 1, reason: 'the track menu opened');
    expect(find.byType(ModalBarrier).evaluate().length, greaterThan(barriers));
    await press(LogicalKeyboardKey.escape);
    await waitFor(tester, () => find.text(l.addToQueue).evaluate().isEmpty, reason: 'Esc closed the menu');
    expect(find.byType(ModalBarrier).evaluate().length, barriers, reason: 'Esc closed it');

    // Ctrl+click picks one by one, Shift+click extends the range.
    Set<int> picked() => c.read(selectionProvider(SelectionKey.all.key)).ids;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.byType(TrackRow).at(0));
    await tester.tap(find.byType(TrackRow).at(2));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(tester);
    expect(picked(), hasLength(2));
    c.read(selectionProvider(SelectionKey.all.key).notifier).clear();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.byType(TrackRow).at(0));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tap(find.byType(TrackRow).at(3));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await settle(tester);
    expect(picked(), hasLength(4), reason: 'Shift+click selects the range');
    c.read(selectionProvider(SelectionKey.all.key).notifier).clear();
    await settle(tester); // the page's back guard follows the selection

    // Alt+Left closes the inner page («Tutti i brani») of the Library tab.
    final libNav = c.read(tabNavigatorKeysProvider)[NavTab.library.index];
    expect(libNav.currentState!.canPop(), isTrue);
    await press(LogicalKeyboardKey.arrowLeft, alt: true);
    await waitFor(tester, () => !libNav.currentState!.canPop(),
        reason: 'Alt+Left closed the page');

    // Mouse side buttons: forward reopens the page, back closes it again.
    Future<void> side(int button) async {
      final g = await tester.createGesture(kind: PointerDeviceKind.mouse, buttons: button);
      await g.down(const Offset(700, 400));
      await g.up();
      await settle(tester);
    }
    await side(kForwardMouseButton);
    expect(libNav.currentState!.canPop(), isTrue, reason: 'forward button reopened the page');
    await side(kBackMouseButton);
    await waitFor(tester, () => !libNav.currentState!.canPop(),
        reason: 'back button closed the page');

    // Alt+Right reopens the page the back button closed, Backspace closes it.
    await press(LogicalKeyboardKey.arrowRight, alt: true);
    expect(libNav.currentState!.canPop(), isTrue, reason: 'Alt+Right reopened the page');
    await press(LogicalKeyboardKey.backspace);
    await waitFor(tester, () => !libNav.currentState!.canPop(), reason: 'Backspace closed the page');

    // Ctrl+F from Home opens Search.
    await tester.tap(find.descendant(of: find.byType(DesktopSidebar), matching: find.text(l.navHome)));
    await settle(tester);
    await press(LogicalKeyboardKey.keyF, ctrl: true);
    expect(c.read(navIndexProvider), NavTab.search.index, reason: 'Ctrl+F from Home opens Search');

    // F5 asks the page for a reload, `/` goes to Search, Ctrl+L opens it with the clipboard link.
    await press(LogicalKeyboardKey.f5);
    expect(c.read(reloadRequestProvider), 1, reason: 'F5 requested a reload');
    await tester.tap(find.descendant(of: find.byType(DesktopSidebar), matching: find.text(l.navHome)));
    await settle(tester);
    await press(LogicalKeyboardKey.slash);
    expect(c.read(navIndexProvider), isNot(NavTab.home.index), reason: '/ leaves Home for the search');
    await tester.tap(find.descendant(of: find.byType(DesktopSidebar), matching: find.text(l.navHome)));
    await settle(tester);
    await Clipboard.setData(const ClipboardData(text: 'https://example.com/a-link'));
    await press(LogicalKeyboardKey.keyL, ctrl: true);
    expect(c.read(navIndexProvider), NavTab.search.index, reason: 'Ctrl+L opens Search');
    expect(c.read(searchControllerProvider(SearchSection.music)).text, 'https://example.com/a-link');

    // Ctrl+, opens the settings, «?» the list of shortcuts, Esc closes it.
    await press(LogicalKeyboardKey.comma, ctrl: true);
    expect(find.byType(SettingsScreen), findsOneWidget, reason: 'Ctrl+, opened the settings');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.slash, character: '?');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.slash);
    await settle(tester, by: const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsOneWidget, reason: '? opened the list');
    await press(LogicalKeyboardKey.escape);
    await waitFor(tester, () => find.byType(AlertDialog).evaluate().isEmpty, reason: 'Esc closed the list');

    // Resize: no layout exception at 1000 and 1920.
    for (final w in [1000.0, 1920.0]) {
      tester.view.physicalSize = Size(w, 800);
      await settle(tester);
      for (final label in [l.navHome, l.yourLibrary]) {
        await tester.tap(find.descendant(of: find.byType(DesktopSidebar), matching: find.text(label)));
        await settle(tester);
      }
    }
    await app.dispose(tester);
  });

  // F-300: real files on the real desktop. First launch migrates the plugin's file, then a truncated
  // settings.json restarts from the .bak.
  testWidgets('settings file: plugin file migrated, then a truncated settings.json restarts from the .bak', (tester) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('codecore-settings');
      addTearDown(() => dir.deleteSync(recursive: true));
      File(p.join(dir.path, 'shared_preferences.json')).writeAsStringSync('{"flutter.theme":"alba","flutter.onboardingDone":true}');

      Future<(JsonFileStore, SettingsStore)> launch() async {
        final file = await JsonFileStore.open(dir);
        installDesktopSettingsFile(file);
        SharedPreferences.resetStatic(); // a new launch has no cached instance
        return (file, await SettingsStore.open());
      }

      var (file, store) = await launch();
      expect(store.readSettings().theme, 'alba', reason: 'migrated from the plugin file');
      await file.makeBackup();
      await store.writeSettings(store.readSettings().copyWith(theme: 'notte'));
      await file.close();

      final main = File(p.join(dir.path, 'settings.json'));
      main.writeAsStringSync(main.readAsStringSync().substring(0, 10));
      (file, store) = await launch();
      expect(file.notice, 'settings_restored_from_backup');
      expect(store.readSettings().theme, 'alba', reason: 'values of the copy');
      await file.close();
      desktopSettingsFile = null;
    });
  });
}
