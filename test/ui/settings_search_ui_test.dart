import 'package:codecore/providers/better_version_providers.dart';
import 'package:codecore/services/library/app_trash.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/data/db/app_database.dart' show Track;
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/permission_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/screens/activity/activity_log_screen.dart';
import 'package:codecore/ui/screens/memory/memory_screen.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/now_playing/player_panels.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/shell/shell_keys.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/settings_search.dart';

const _desktop = Size(1280, 900);

Finder _index() => find.byKey(const ValueKey('settings-card-appearance'));

String _typed(WidgetTester t) => t.widget<TextField>(find.byType(TextField)).controller!.text;

Future<Map<String, Object?>> _prefs() async {
  final p = await SharedPreferences.getInstance();
  return {for (final k in p.getKeys()) k: p.get(k)};
}

Future<void> _back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
}

Future<void> _tapResult(WidgetTester t, String id) async {
  await t.ensureVisible(searchResult(id));
  await t.pumpAndSettle();
  await t.tap(searchResult(id));
  await t.pumpAndSettle();
}

class _Granted extends AudioPermission {
  @override
  bool build() => true;
}

void main() {
  testWidgets('the search finds the trash, and opening it offers «Ripristina»', (t) async {
    final entry = AppTrashEntry(
      dir: '/t/1', trackId: 1, originalPath: '/m/a.mp3', title: 'Vecchio file',
      deletedAt: DateTime.now(), meta: const {},
    );
    final h = await pumpSettings(t, overrides: [appTrashProvider.overrideWithValue(_Trash([entry])), audioPermissionProvider.overrideWith(_Granted.new)]);
    await searchFor(t, 'cestino');
    await _tapResult(t, 'L19');
    await t.tap(find.text('Cestino dell’app'));
    await t.pumpAndSettle();
    expect(find.text('Ripristina'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('empty field: the index; typing: results by page with their path; nothing is saved', (t) async {
    final semantics = t.ensureSemantics();
    final h = await pumpSettings(t);
    final before = await _prefs();
    expect(_index(), findsOneWidget);
    await searchFor(t, 'cuffie');
    expect(_index(), findsNothing);
    expect(searchResult('R15'), findsOneWidget);
    expect(searchResult('R16'), findsNothing, reason: 'no device chosen: the row is not there');
    expect(find.textContaining('Riproduzione \u203a '), findsOneWidget);
    expect(t.getSemantics(find.text('1 risultato')), isSemantics(isLiveRegion: true));
    expect(t.getSize(searchResult('R15')).height, greaterThanOrEqualTo(48));
    await searchFor(t, 'giga');
    expect(find.textContaining('Trovato come «giga»'), findsWidgets);
    expect(await _prefs(), before);
    await t.tap(find.byTooltip('Cancella ricerca'));
    await t.pumpAndSettle();
    expect(_index(), findsOneWidget);
    semantics.dispose();
    await h.dispose(t);
  });

  testWidgets('a row not shown now is not offered; an exception of AV5 still is', (t) async {
    final h = await pumpSettings(t, overrides: [audioPermissionProvider.overrideWith(_Granted.new)]);
    ProviderScope.containerOf(t.element(find.byType(SettingsScreen)))
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(mobileData: true));
    await searchFor(t, 'permessi');
    expect(searchResult('L1'), findsNothing);
    await searchFor(t, 'anticipare');
    expect(searchResult('N2'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('order: a guarded page of the Library tab is asked, not dropped', (t) async {
    var asked = 0;
    final h = await pumpSettings(
      t,
      wrap: (screen) => Consumer(
        builder: (_, ref, _) => Stack(
          children: [
            Offstage(
              child: Navigator(
                key: ref.watch(tabNavigatorKeysProvider)[NavTab.library.index],
                onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => const SizedBox()),
              ),
            ),
            screen,
          ],
        ),
      ),
    );
    final container = ProviderScope.containerOf(t.element(find.byType(SettingsScreen)));
    container.read(tabNavigatorKeysProvider)[NavTab.library.index].currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) asked++;
          },
          child: const Text('editor'),
        ),
      ),
    );
    await t.pumpAndSettle();
    await searchFor(t, 'ordine');
    await _tapResult(t, 'ListSort');
    expect(find.text('editor', skipOffstage: false), findsOneWidget);
    expect(asked, 1);
    expect(container.read(navIndexProvider), NavTab.library.index);
    await h.dispose(t);
  });

  testWidgets('nothing found: the message and words that fill the field', (t) async {
    final h = await pumpSettings(t);
    await searchFor(t, 'televisore');
    expect(find.text('Niente trovato per «televisore»'), findsOneWidget);
    for (final word in ['tema', 'cuffie', 'dati mobili']) {
      expect(find.widgetWithText(OutlinedButton, word), findsOneWidget);
    }
    await t.tap(find.widgetWithText(OutlinedButton, 'cuffie'));
    await t.pumpAndSettle();
    expect(_typed(t), 'cuffie');
    expect(searchResult('R15'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('computer: only the words that find something there are proposed', (t) async {
    final h = await pumpSettings(t, size: _desktop);
    await searchFor(t, 'televisore');
    expect(find.widgetWithText(OutlinedButton, 'tema'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('phone: Back from a result shows the results again, then Back empties the search', (t) async {
    final h = await pumpSettings(t);
    await searchFor(t, 'cuffie');
    await _tapResult(t, 'R15');
    expect(find.byType(SettingsPageView), findsOneWidget);
    await _back(t);
    expect(find.byType(SettingsPageView), findsNothing);
    expect(searchResult('R15'), findsOneWidget);
    expect(_typed(t), 'cuffie');
    await _back(t);
    expect(_typed(t), '');
    expect(_index(), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('computer: a result changes the right pane only, «Altre opzioni» too; Esc empties the field', (t) async {
    final h = await pumpSettings(t, size: _desktop);
    await t.tap(find.byKey(const ValueKey('settings-card-backup')));
    await t.pumpAndSettle();
    await searchFor(t, 'caratteri');
    await _tapResult(t, 'A8');
    expect(find.byType(TextField), findsOneWidget, reason: 'no route on top of the index');
    expect(t.widget<SettingsPageView>(find.byType(SettingsPageView)).page, SettingsPage.appearance);
    await searchFor(t, 'quanti volta');
    await _tapResult(t, 'O16');
    expect(t.widget<SettingsPageView>(find.byType(SettingsPageView)).advanced, isNotNull);
    expect(find.byType(TextField), findsOneWidget);
    await t.tap(find.byType(TextField));
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(_typed(t), '');
    await t.tap(find.byTooltip('Indietro'));
    await t.pumpAndSettle();
    expect(t.widget<SettingsPageView>(find.byType(SettingsPageView)).advanced, isNull);
    await h.dispose(t);
  });

  testWidgets('computer: a space typed in the field is text, not play/pause', (t) async {
    var played = 0;
    final keys = shortcutBindings({for (final a in ShortcutAction.values) a: () => played++});
    final h = await pumpSettings(
      t,
      size: _desktop,
      wrap: (screen) => ShellKeys(bindings: keys.bindings, textOnly: keys.textOnly, child: screen),
    );
    await t.tap(find.byType(TextField));
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    expect(played, 0);
    await h.dispose(t);
  });

  testWidgets('settings changed elsewhere: without a song, a notice and no navigation', (t) async {
    final h = await pumpSettings(t);
    for (final (q, id) in [('velocità', 'PlaybackSpeed'), ('traslitterazione', 'Romanization')]) {
      await searchFor(t, q);
      expect(find.textContaining('Si cambia da: '), findsWidgets);
      await t.ensureVisible(searchResult(id));
      await t.pumpAndSettle();
      // Not to the end: the snackbar would be gone.
      await t.tap(searchResult(id));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('Apri un brano per cambiarla'), findsOneWidget);
      expect(find.byType(NowPlayingScreen), findsNothing);
      expect(find.byType(PlayerPanels), findsNothing);
      ScaffoldMessenger.of(t.element(find.byType(SettingsScreen))).removeCurrentSnackBar();
      await t.pumpAndSettle();
    }
    await h.dispose(t);
  });

  testWidgets('order opens the Library tab; memory and log open their screens', (t) async {
    final h = await pumpSettings(t);
    final container = ProviderScope.containerOf(t.element(find.byType(SettingsScreen)));
    await searchFor(t, 'ordine');
    await t.ensureVisible(searchResult('ListSort'));
    await t.pumpAndSettle();
    // Not to the end: the snackbar would be gone.
    await t.tap(searchResult('ListSort'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(container.read(navIndexProvider), NavTab.library.index);
    expect(find.text('“Ordina per” si cambia dentro ogni pagina della Libreria'), findsOneWidget);
    ScaffoldMessenger.of(t.element(find.byType(SettingsScreen))).removeCurrentSnackBar();
    await t.pumpAndSettle();
    for (final (q, id, screen) in [('memoria', 'Memory', MemoryScreen), ('registro', 'Log', ActivityLogScreen)]) {
      await searchFor(t, q);
      await t.ensureVisible(searchResult(id));
      await t.pumpAndSettle();
      await t.tap(searchResult(id));
      // Both screens may spin while they read: never settle.
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(screen), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
    }
    await h.dispose(t);
  });

  for (final (q, id, screen) in [('velocità', 'PlaybackSpeed', NowPlayingScreen), ('traslitterazione', 'Romanization', PlayerPanels)]) {
    testWidgets('with a song, «$q» opens where it is changed', (t) async {
      final h = await pumpSettings(t, tracks: 1);
      await t.runAsync(() async {
        final List<Track> rows = await h.db.select(h.db.tracks).get();
        await h.handler.playQueue([QueueId(rows.first.id)], 0);
      });
      await searchFor(t, q);
      await t.ensureVisible(searchResult(id));
      await t.tap(searchResult(id));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(screen), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await h.dispose(t);
    });
  }

  testWidgets('text at 200 %: results and empty state without overflow', (t) async {
    final h = await pumpSettings(t, size: const Size(360, 780), textScale: 2);
    for (final q in ['cuffie', 'televisore', 'giga']) {
      await searchFor(t, q);
      expect(t.takeException(), isNull, reason: q);
    }
    await h.dispose(t);
  });

  testWidgets('light theme: results and empty state build', (t) async {
    final h = await pumpSettings(t, colors: CcColors.chiaro);
    for (final q in ['cuffie', 'televisore']) {
      await searchFor(t, q);
      expect(t.takeException(), isNull, reason: q);
    }
    expect(find.byType(OutlinedButton), findsWidgets);
    await h.dispose(t);
  });
}

class _Trash implements AppTrash {
  _Trash(this.entries);
  final List<AppTrashEntry> entries;
  @override
  Future<List<AppTrashEntry>> list() async => entries;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}
