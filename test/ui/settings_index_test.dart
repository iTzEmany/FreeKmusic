import 'package:codecore/data/repositories/track_kinds.dart' show LibraryFilter;
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/ui/screens/settings/playback_tiles.dart';
import 'package:codecore/ui/screens/settings/icon_follow_tile.dart';
import 'package:codecore/providers/karaoke_providers.dart';
import 'package:codecore/providers/equalizer_providers.dart';
import 'package:codecore/providers/app_icon_providers.dart';
import 'package:codecore/core/platform.dart' show debugIsAndroidOverride, debugIsDesktopOverride;
import 'package:codecore/providers/jam_gate_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/custom_themes_providers.dart';
import 'package:codecore/providers/tray_providers.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/shell/shell_keys.dart' show ShortcutAction;
import 'package:codecore/core/theme/custom_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

const _titles = [
  'Aspetto',
  'Riproduzione',
  'Libreria',
  'Memoria',
  'Online e download',
  'Daylist',
  'Rete e dispositivi',
  'Backup',
  'Informazioni e aiuto',
  'Registro',
];

void _size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  debugIsDesktopOverride = w >= 840;
  addTearDown(() {
    t.view.reset();
    debugIsDesktopOverride = null;
  });
}

ProviderContainer _container(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(SettingsScreen)));

Finder _card(String id) => find.byKey(ValueKey('settings-card-$id'));

bool _selected(WidgetTester t, String id) =>
    t.widgetList<Semantics>(find.ancestor(of: _card(id), matching: find.byType(Semantics))).first.properties.selected == true;

void main() {
  testWidgets('desktop: Informazioni e aiuto holds the About rows only, no import thresholds', (t) async {
    _size(t, 1280, 1600);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    await t.tap(find.text('Informazioni e aiuto'));
    await t.pumpAndSettle();
    expect(find.text('Licenze'), findsOneWidget);
    expect(find.textContaining('importazione'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('desktop: Chiudi nella barra di sistema follows the tray; phone has no such option', (t) async {
    _size(t, 1280, 1600);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    await t.tap(find.text('Riproduzione'));
    await t.pumpAndSettle();
    final tile = find.byKey(const ValueKey('close-to-tray'));
    expect(t.widget<SwitchListTile>(tile).onChanged, isNull, reason: 'no tray in tests');
    await h.dispose(t);

    final h2 = await Harness.create(t);
    await h2.pump(t, const Scaffold(body: SettingsScreen()), extraOverrides: [trayAvailableProvider.overrideWithValue(true)]);
    await t.tap(find.text('Riproduzione'));
    await t.pumpAndSettle();
    final before = h2.store.readSettings().closeToTray; // on by default on Windows
    await t.tap(tile);
    await t.pumpAndSettle();
    expect(h2.store.readSettings().closeToTray, !before);
    await h2.dispose(t);
  });

  testWidgets('phone index shows 10 cards with summaries', (t) async {
    _size(t, 400, 800);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    for (final s in _titles) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    expect(find.textContaining('Notte'), findsOneWidget);
    expect(
      find.text('Dissolvenza'),
      findsNothing,
      reason: 'tiles live on the pages',
    );
    await h.dispose(t);
  });

  testWidgets('the index has no group titles, Daylist among the cards, and the last card clears the dock', (t) async {
    _size(t, 400, 800);
    final h = await Harness.create(t);
    await h.pump(
      t,
      MediaQuery(
        data: MediaQueryData(size: const Size(400, 800), padding: const EdgeInsets.only(bottom: 120)),
        child: const Scaffold(body: SettingsScreen()),
      ),
    );
    expect(find.text('Musica'), findsNothing);
    expect(find.text('Statistiche'), findsNothing);
    expect(find.text('Daylist'), findsOneWidget);
    // Scrolled to the end the last card ends above the dock (800 - 120).
    await t.drag(find.byType(ListView), const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(t.getBottomLeft(_card('log')).dy, lessThanOrEqualTo(680));
    expect(t.getSize(_card('log')).height, greaterThanOrEqualTo(48));
    await t.tap(_card('about'));
    await t.pumpAndSettle();
    expect(find.byType(SettingsPageView), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('downloads: Online has location and quality, the rest is in «Download da YouTube»; Library has none', (t) async {
    _size(t, 400, 3000);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen(initial: SettingsPage.online)));
    expect(find.text('Qualità dei download'), findsOneWidget);
    expect(find.byKey(const ValueKey('setting-O16')), findsNothing, reason: 'only named in the box');
    expect(find.text('Fasce del giorno'), findsNothing);
    await t.tap(find.byKey(const ValueKey('settings-more-av8')));
    await t.pumpAndSettle();
    expect(find.text('Download da YouTube'), findsOneWidget);
    expect(find.byKey(const ValueKey('setting-O16')), findsOneWidget);
    await h.dispose(t);

    final h2 = await Harness.create(t);
    await h2.pump(t, const Scaffold(body: SettingsScreen(initial: SettingsPage.library)));
    expect(find.text('Qualità dei download'), findsNothing);
    expect(find.text('Backup automatico'), findsNothing);
    await h2.dispose(t);
  });

  testWidgets('«Altre opzioni» counts and names only what is there now', (t) async {
    _size(t, 400, 3000);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen(initial: SettingsPage.library)));
    Finder count(int n) => find.descendant(
        of: find.byKey(const ValueKey('settings-more-av4')), matching: find.text('$n impostazioni che servono di rado.'));
    expect(count(2), findsOneWidget, reason: 'offline off: switch and space used');
    // Three names, then how many are left (AV3 holds seven).
    expect(
      find.descendant(of: find.byKey(const ValueKey('settings-more-av3')), matching: find.text('+4')),
      findsOneWidget,
    );
    ProviderScope.containerOf(t.element(find.byType(SettingsScreen)))
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(offlineAuto: true));
    await t.pumpAndSettle();
    expect(count(5), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('F-1630: with reduced motion the spinning cover is off and says why; the saved value stays', (t) async {
    _size(t, 400, 1600);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.appearance, advanced: SettingsAdvanced.av1)));
    final notifier = ProviderScope.containerOf(t.element(find.byType(SettingsPageView))).read(settingsProvider.notifier);
    notifier.update((s) => s.copyWith(spinCover: true, reducedMotion: true));
    await t.pumpAndSettle();
    final tile = t.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Copertina che ruota'));
    expect((tile.value, tile.onChanged), (false, null));
    expect(find.text('Spenta da Animazioni ridotte'), findsOneWidget);
    expect(h.store.readSettings().spinCover, isTrue);
    await h.dispose(t);
  });

  testWidgets('F-1636: on a computer without an engine the equalizer row is off and says why', (t) async {
    _size(t, 1280, 1600);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.playback)),
        extraOverrides: [equalizerProvider.overrideWithValue(null)]);
    expect(t.widget<ListTile>(find.widgetWithText(ListTile, 'Equalizzatore')).enabled, isFalse);
    expect(find.text('L’equalizzatore non è disponibile sul computer.'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('F-1636: a launcher that cannot change the icon, and no separation service, leave the rows off with the reason', (t) async {
    _size(t, 400, 1600);
    debugIsDesktopOverride = false;
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: Column(children: [IconFollowTile(), KaraokeTile()])), extraOverrides: [
      appIconSupportedProvider.overrideWithValue(false),
      separationServiceProvider.overrideWithValue(null),
    ]);
    expect(t.widgetList<SwitchListTile>(find.byType(SwitchListTile)).map((w) => w.onChanged), [null, null]);
    expect(find.textContaining('non lo permette'), findsOneWidget);
    expect(find.textContaining('karaoke non è disponibile'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('entry opens its page with no group title', (t) async {
    _size(t, 400, 1200);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    await t.tap(find.text('Riproduzione'));
    await t.pumpAndSettle();
    expect(find.byType(SettingsPageView), findsOneWidget);
    expect(find.byKey(const ValueKey('setting-R11')), findsNothing, reason: 'in «Altre opzioni»');
    expect(find.text('Stesso volume per tutti i brani'), findsOneWidget);
    // No panel title repeats the page: the title is only in the app bar.
    expect(find.text('Riproduzione'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets(
    'network page without paired devices: none listed, the card says «Solo Wi-Fi»',
    (t) async {
      _size(t, 400, 1200);
      debugIsAndroidOverride = true;
      addTearDown(() => debugIsAndroidOverride = null);
      final h = await Harness.create(t);
      await h.pump(t, const Scaffold(body: SettingsScreen()));
      expect(find.text('Solo Wi-Fi'), findsOneWidget);
      await t.tap(find.text('Rete e dispositivi'));
      await t.pumpAndSettle();
      expect(find.text('Usa i dati mobili'), findsOneWidget);
      expect(find.text('Dispositivi associati'), findsNothing);
      await h.dispose(t);
    },
  );

  testWidgets('network: unblocking removes the entry without reopening', (
    t,
  ) async {
    _size(t, 400, 3000); // the mobile data group (185.2) pushes the blocked devices down
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    _container(t).read(jamGateProvider).block('abcdefgh', 'Mario Blocked');
    await t.tap(find.text('Rete e dispositivi'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('settings-more-av9')));
    await t.pumpAndSettle();
    expect(find.text('Mario Blocked'), findsOneWidget);
    await t.tap(find.text('Sblocca'));
    await t.pumpAndSettle();
    expect(find.text('Mario Blocked'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('online page keeps enrich and auto tiles', (t) async {
    _size(t, 400, 1200);
    final h = await Harness.create(t);
    await h.pump(
      t,
      const Scaffold(body: SettingsScreen(initial: SettingsPage.online)),
    );
    expect(find.text('Completa i dati di tutti i brani'), findsOneWidget);
    expect(find.text('Completa da solo i brani nuovi'), findsOneWidget);
    expect(find.text('Testi automatici'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('backup page keeps create and restore', (t) async {
    _size(t, 400, 1200);
    final h = await Harness.create(t);
    await h.pump(
      t,
      const Scaffold(body: SettingsScreen(initial: SettingsPage.backup)),
    );
    expect(find.text('Crea backup'), findsOneWidget);
    expect(find.text('Ripristina da backup'), findsOneWidget);
    expect(find.text('Backup automatico'), findsOneWidget, reason: 'F-1018: moved here from Libreria');
    expect(find.textContaining('Il backup contiene'), findsOneWidget);
    expect(find.text('Sposta tutto su un altro dispositivo'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('backup page: automatic backup on with no folder says «Scegli dove salvarlo»', (t) async {
    _size(t, 400, 1600);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen(initial: SettingsPage.backup)));
    _container(t).read(settingsProvider.notifier).update((s) => s.copyWith(autoBackup: true, backupFolder: ''));
    await t.pumpAndSettle();
    expect(find.text('Scegli dove salvarlo'), findsWidgets);
    await h.dispose(t);
  });

  testWidgets('library summary counts all tracks, not the search result', (
    t,
  ) async {
    _size(t, 400, 800);
    final h = await Harness.create(t, tracks: 3);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    expect(find.textContaining('3 brani'), findsOneWidget);
    // A list filter that leaves nothing to show does not change the summary.
    _container(t).read(libraryFilterProvider(ListScreen.tracks).notifier).set(LibraryFilter.stream);
    await t.pumpAndSettle();
    expect(find.textContaining('3 brani'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('index at 150 % with a long summary', (t) async {
    _size(t, 360, 780);
    final h = await Harness.create(t);
    await h.pump(
      t,
      Builder(
        builder: (c) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
          child: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );
    final c = _container(t);
    c
        .read(customThemesProvider.notifier)
        .put(
          const CustomTheme(
            id: 'long',
            name: 'Un tema dal nome molto lungo che non sta in una riga sola',
          ),
        );
    c
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(theme: customThemeSettingValue('long')));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    final summary = find.textContaining('Un tema dal nome');
    expect(summary, findsOneWidget);
    expect(t.widget<Text>(summary).maxLines, 3);
    // Above 1.3 the cards are in one column.
    expect(t.getTopLeft(_card('appearance')).dx, t.getTopLeft(_card('playback')).dx);
    await h.dispose(t);
  });

  testWidgets('desktop shows index and page side by side', (t) async {
    _size(t, 1280, 800);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    final index = t.getRect(_card('appearance'));
    final tile = t.getRect(find.text('Tema'));
    expect(tile.left, greaterThanOrEqualTo(index.left + 280));
    await t.tap(_card('backup'));
    await t.pumpAndSettle();
    expect(find.text('Crea backup'), findsOneWidget);
    expect(_selected(t, 'backup'), isTrue);
    await h.dispose(t);
  });

  testWidgets('resize across the breakpoint keeps the page', (t) async {
    _size(t, 1280, 800);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    await t.tap(_card('backup'));
    await t.pumpAndSettle();
    t.view.physicalSize = const Size(400, 800);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Tema'), findsNothing);
    t.view.physicalSize = const Size(1280, 800);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(_selected(t, 'backup'), isTrue);
    expect(find.text('Crea backup'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('index entries take keyboard focus', (t) async {
    _size(t, 1280, 800);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    final entry = find.descendant(of: _card('playback'), matching: find.byType(InkWell));
    bool focused() =>
        FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<InkWell>() == t.widget<InkWell>(entry);
    for (var i = 0; i < 20 && !focused(); i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
    }
    expect(focused(), isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(_selected(t, 'playback'), isTrue);
    await h.dispose(t);
  });

  testWidgets('desktop: Scorciatoie lists the whole table', (t) async {
    _size(t, 1280, 2400);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    await t.tap(find.text('Scorciatoie'));
    await t.pumpAndSettle();
    for (final a in ShortcutAction.values) {
      expect(find.byKey(ValueKey('shortcut-${a.name}')), findsOneWidget, reason: a.name);
    }
    await h.dispose(t);
  });

  testWidgets('phone: text size is shown, blurred bars are named in «Altre opzioni», no Scorciatoie', (t) async {
    _size(t, 400, 1200);
    final h = await Harness.create(t);
    await h.pump(
      t,
      const Scaffold(body: SettingsScreen(initial: SettingsPage.appearance)),
    );
    expect(find.text('Dimensione testo'), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const ValueKey('settings-more-av1')), matching: find.text('Barre sfocate')),
      findsOneWidget,
    );
    await h.pump(t, const Scaffold(body: SettingsScreen()));
    expect(find.text('Scorciatoie'), findsNothing);
    await h.dispose(t);
  });
}
