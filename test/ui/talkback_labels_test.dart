// TalkBack labels fixed after the phone round of phase 83 (D-381): one node per
// control, each with its own name.
import 'dart:io';
import 'dart:ui' show SemanticsAction, Tristate;

import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/ui/screens/activity/offline_section.dart';
import 'package:codecore/ui/screens/devices/continue_ui.dart';
import 'package:codecore/ui/widgets/offline_choice.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/screens/home/cover_fan.dart';
import 'package:codecore/data/repositories/device_inventory_repository.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/providers/history_providers.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/data/backup/track_resolver.dart';
import 'package:codecore/data/rules/rule_ast.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/ui/screens/home/home_bottom_rows.dart';
import 'package:codecore/ui/screens/move/move_progress.dart';
import 'package:codecore/ui/screens/move/move_screens.dart';
import 'package:codecore/ui/screens/move/move_summary.dart';
import 'package:codecore/ui/screens/smart/smart_filter_model.dart';
import 'package:codecore/ui/screens/smart/smart_filter_widgets.dart';

import 'continue_ui_test.dart' show FakeContinue, state;

import 'package:codecore/ui/screens/home/home_blocks.dart';
import 'package:codecore/ui/widgets/sort_bar.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/ui/screens/podcast/podcast_detail_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/widgets/cc_search_field.dart';
import 'package:codecore/providers/nav_providers.dart' show SearchSection;
import 'package:codecore/ui/screens/search/search_section_bar.dart';
import 'package:codecore/ui/screens/library/library_shortcuts.dart';
import 'package:codecore/ui/widgets/shuffle_button.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/settings_groups.dart';

// Changed by 270.8: names and texts of the glossary.
void main() {
  late SemanticsHandle handle;
  setUp(
    () => handle = TestWidgetsFlutterBinding.ensureInitialized()
        .ensureSemantics(),
  );
  tearDown(() => handle.dispose());

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets(
    'track row: one tappable node named by title and artist; queue handle hidden',
    (tester) async {
      phone(tester);
      var taps = 0;
      final h = await Harness.create(tester, tracks: 1);
      final t = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!
          .first;
      await h.pump(
        tester,
        Scaffold(
          body: SizedBox(
            height: 64,
            child: ReorderableListView(
              buildDefaultDragHandles: false,
              onReorderItem: (_, _) {},
              children: [
                LiveTrackRow(
                  key: const ValueKey('r'),
                  track: t,
                  variant: TrackRowVariant.queue,
                  reorderIndex: 0,
                  onTap: () => taps++,
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel('Song 0, Artist'), findsOneWidget);
      // TalkBack's double tap is the tap action of the named node: it plays.
      tester.semantics.tap(find.semantics.byLabel('Song 0, Artist'));
      expect(taps, 1);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(
        find.ancestor(
          of: find.byIcon(Icons.drag_handle_rounded),
          matching: find.byType(ExcludeSemantics),
        ),
        findsOneWidget,
      );
      await h.dispose(tester);
    },
  );

  testWidgets('shuffle: the state is announced once, as a button', (
    tester,
  ) async {
    final h = await Harness.create(tester, tracks: 1);
    await h.pump(
      tester,
      Scaffold(
        body: Column(
          children: [
            ShufflePill(ids: const []),
            const ShuffleModeButton(),
          ],
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Casuale: spenta'),
      findsNWidgets(2),
    ); // one per control
    expect(
      tester.getSemantics(find.byType(ShufflePill)).flagsCollection.isButton,
      isTrue,
    );
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await h.dispose(tester);
  });

  testWidgets('home: Play next to «Casuale su tutto» is its own button', (
    tester,
  ) async {
    final h = await Harness.create(tester, tracks: 1);
    await h.pump(tester, const Scaffold(body: ShuffleHero()));
    final play = tester.getSemantics(find.bySemanticsLabel('Riproduci'));
    expect(play.flagsCollection.isButton, isTrue);
    expect(play.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    await h.dispose(tester);
  });

  testWidgets('the Search buttons say name, place and the picked one', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('it'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildThemeFromColors(CcColors.notte, false),
      home: Scaffold(
        body: SearchSectionBar(sections: SearchSection.values, selected: SearchSection.music, onSelect: (_) {}),
      ),
    ));
    final music = tester.getSemantics(find.bySemanticsLabel('Musica, Scheda 1 di 3'));
    expect(music.flagsCollection.isSelected, Tristate.isTrue);
    expect(find.bySemanticsLabel('Radio, Scheda 3 di 3'), findsOneWidget);
  });

  testWidgets('search field is named by its hint', (tester) async {
    final c = TextEditingController();
    addTearDown(c.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CcSearchField(controller: c, hint: 'Cerca…'),
          ),
        ),
      ),
    );
    final node = tester.getSemantics(
      find.bySemanticsLabel(RegExp('Cerca…')).first,
    );
    expect(node.flagsCollection.isTextField, isTrue);
  });

  testWidgets('cover fan: the closed fan says what it shows', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildThemeFromColors(CcColors.notte, false),
          home: const Scaffold(
            body: CoverFan(
              albums: [
                AlbumSummary(
                  albumKey: 'k',
                  title: 'T',
                  artist: 'A',
                  variousArtists: false,
                  trackCount: 1,
                  durationMs: 1000,
                  year: null,
                  coverKey: null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Mostra i brani aggiunti da poco'),
      findsOneWidget,
    );
  });

  testWidgets('library shortcut without a count is read by name only', (
    tester,
  ) async {
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      Scaffold(
        body: LibraryShortcuts(
          items: [LibraryShortcut(label: 'Cronologia', onTap: () {})],
        ),
      ),
    );
    expect(find.bySemanticsLabel('Cronologia'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('library sort button: the tap action opens the sort sheet', (
    tester,
  ) async {
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      Scaffold(
        body: SortBar(
          countLabel: '3 brani',
          screen: ListScreen.playlists,
          sort: SortSpec.title,
          onChanged: (_) {},
        ),
      ),
    );
    tester.semantics.tap(find.semantics.byLabel(RegExp('^Ordina per')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ultimo ascolto'), findsWidgets);
    await h.dispose(tester);
  });

  testWidgets('bottom tab: read once, and its tap action switches tab', (
    tester,
  ) async {
    phone(tester);
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const AppShell());
    // The tab is the button: the page it opens has a header with the same name.
    final tab = find.semantics.byPredicate((n) => n.label == 'Libreria' && n.flagsCollection.isButton);
    expect(tab, findsOneWidget); // not «Libreria\nLibreria»
    expect(
      tab.evaluate().single.getSemanticsData().hasAction(SemanticsAction.tap),
      isTrue,
    );
    tester.semantics.tap(tab);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(tab.evaluate().single.flagsCollection.isSelected, Tristate.isTrue);
    await h.dispose(tester);
  });

  testWidgets(
    'continue rows: one named, tappable node each; disabled ones say why',
    (tester) async {
      phone(tester);
      final h = await Harness.create(tester, tracks: 1);
      await h.pump(
        tester,
        const Scaffold(
          body: ContinueSection(jamActive: false, onOutcome: _ignore),
        ),
        extraOverrides: [
          continueProvider.overrideWith(() => FakeContinue(state())),
        ],
      );
      final send = tester.getSemantics(
        find.widgetWithText(ListTile, 'Continua su Pc'),
      );
      expect(send.label, contains('Continua su Pc'));
      expect(send.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      final off = tester.getSemantics(find.widgetWithText(ListTile, 'Tablet'));
      expect(off.label, contains("Aggiorna l’app per continuare qui"));
      expect(off.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'continue pill: one button with name and track, plus a named dismiss',
    (tester) async {
      phone(tester);
      final h = await Harness.create(tester, tracks: 1);
      await h.pump(
        tester,
        const Scaffold(body: ContinueSuggestionPill()),
        extraOverrides: [
          continueProvider.overrideWith(() => FakeContinue(state())),
          continueSuggestionProvider.overrideWithValue(
            const ContinueSuggestion(
              peerId: 'a',
              peerName: 'Pc',
              title: 'Sale e Vento',
              artist: '',
              trackKey: 'k',
            ),
          ),
        ],
      );
      final pill = tester.getSemantics(
        find.bySemanticsLabel(RegExp('Su Pc sta suonando Sale e Vento')),
      );
      expect(pill.label, contains('Continua qui'));
      expect(pill.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(find.byTooltip('Non ora'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'podcast page: named search, filters, order, episode menu, selection bar and result count',
    (tester) async {
      // Tall: the 200 dp cover header must leave the episodes on screen.
      tester.view.physicalSize = const Size(400, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 1);
      final pid = await PodcastRepository(h.db).subscribe(
        'https://x/feed',
        PodcastFeed(
          title: 'Show',
          episodes: [
            for (final g in ['a', 'b'])
              PodcastEpisodeInfo(
                guid: g,
                title: 'Episode $g',
                audioUrl: 'https://x/$g.mp3',
                publishedAt: DateTime.utc(2026, 10, g == 'a' ? 1 : 2),
              ),
          ],
        ),
        now: DateTime.now().millisecondsSinceEpoch,
      );
      await h.pump(tester, PodcastDetailScreen(podcastId: pid));
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.bySemanticsLabel('Cerca negli episodi'), findsWidgets);
      for (final f in ['Non ascoltati', 'Scaricati', 'Iniziati']) {
        final chip = find.semantics.byLabel(f);
        expect(chip, findsOneWidget);
        expect(
          chip.evaluate().single.flagsCollection.isSelected,
          Tristate.isFalse,
        );
      }
      expect(find.byTooltip('Mostra prima i più vecchi'), findsOneWidget);
      expect(find.byTooltip('Altre azioni'), findsWidgets);
      // A filter narrows the list and the count is announced as a live region.
      await tester.tap(find.byKey(const ValueKey('filter-started')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.semantics.byLabel('0 risultati'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('filter-started')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.longPress(find.text('Episode a'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byTooltip('Azioni'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'Offline settings: switch, list toggles, cap slider, «Scarica ora» and «Svuota» are named controls',
    (tester) async {
      phone(tester);
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        const Scaffold(body: SingleChildScrollView(child: OfflineTiles())),
      );
      final sw = tester.getSemantics(find.bySemanticsLabel(RegExp('Scarica da solo i brani')).first);
      expect(sw.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      tester.semantics.tap(find.semantics.byLabel(RegExp('Scarica da solo i brani')).first);
      await tester.pump(const Duration(milliseconds: 300));
      for (final l in ['Preferiti', 'Daylist del momento', 'Ultimi 50 ascoltati']) {
        final n = tester.getSemantics(find.bySemanticsLabel(l));
        expect(n.getSemanticsData().hasAction(SemanticsAction.tap), isTrue, reason: l);
        expect(n.flagsCollection.isChecked, isNot(Tristate.none), reason: l);
      }
      expect(find.semantics.byValue(RegExp("^Spazio per l’Offline: ")), findsOneWidget);
      final now = tester.getSemantics(find.bySemanticsLabel('Scarica ora'));
      expect(now.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      final clear = tester.getSemantics(find.bySemanticsLabel('Svuota'));
      expect(clear.flagsCollection.isButton, isTrue);
      await h.dispose(tester);
    },
  );

  testWidgets('Offline section in Activity: one node with name, progress and space', (
    tester,
  ) async {
    phone(tester);
    final h = await Harness.create(tester);
    await h.pump(tester, const Scaffold(body: OfflineSection()));
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(offlineAuto: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel(RegExp('^Offline: 0 di 0 brani, ')), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('«Offline» choice: «Gestiti da soli» says its state aloud, not only with a check', (
    tester,
  ) async {
    phone(tester);
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      Consumer(
        builder: (c, ref, _) => Scaffold(
          body: TextButton(
            onPressed: () => offlineChoiceFlow(c, ref, mark: 'p:x', tracks: const []),
            child: const Text('open'),
          ),
        ),
      ),
    );
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(offlinePlaylists: ['p:x']));
    await tester.pump();
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.bySemanticsLabel('Gestiti da soli, attivo'), findsOneWidget);
    await h.dispose(tester);
  });

  group('«Riprendi quando si collega» (R-344)', () {
    const channel = MethodChannel('codecore/audio');
    void fake(Map<String, Object?> reply, {bool companion = false}) =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (c) async => switch (c.method) {
              'bluetoothBonded' => reply,
              'companionSupported' => companion,
              'companionAssociations' => <String>[],
              'requestBluetoothPermission' => false,
              _ => null,
            });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    Future<Harness> open(WidgetTester tester) async {
      phone(tester);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        const Scaffold(body: SingleChildScrollView(child: ResumeDevicesTiles())),
      );
      await tester.pumpAndSettle();
      return h;
    }

    testWidgets('device switches and «Riprendi da solo» are named controls', (
      tester,
    ) async {
      fake({
        'permission': true,
        'outputs': [
          {'name': 'JBL Flip', 'address': 'AA:01'},
        ],
      }, companion: true);
      final h = await open(tester);
      expect(find.bySemanticsLabel(RegExp('La coda riparte da dove era')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Riprendi con JBL Flip')), findsWidgets);
      final sw = tester.getSemantics(find.byType(Switch).first);
      expect(sw.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      ProviderScope.containerOf(tester.element(find.byType(ResumeDevicesTiles)))
          .read(settingsProvider.notifier)
          .update((s) => s.copyWith(resumeDevices: ['AA:01']));
      await tester.pumpAndSettle();
      final auto = tester.getSemantics(find.byType(Switch).last);
      expect(auto.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(find.bySemanticsLabel(RegExp('Riprendi da solo')), findsWidgets);
      await h.dispose(tester);
      debugDefaultTargetPlatformOverride = null;
    });

    for (final (name, reply, text) in [
      ('empty', {'permission': true, 'outputs': []}, 'Nessun dispositivo Bluetooth abbinato'),
      ('failed', {'permission': true, 'outputs': [], 'ok': false}, 'Impossibile leggere i dispositivi Bluetooth'),
      ('permission', {'permission': false, 'outputs': []}, 'Serve il permesso Bluetooth per vedere i dispositivi'),
    ]) {
      testWidgets('$name message is read by TalkBack', (tester) async {
        fake(reply);
        final h = await open(tester);
        expect(find.bySemanticsLabel(RegExp(text)), findsOneWidget);
        await h.dispose(tester);
        debugDefaultTargetPlatformOverride = null;
      });
    }
  });

  group('rules on device and «Un anno fa oggi» (phase 178)', () {
    testWidgets('flag card: its name is a header; «Presente su» rows say device and sync state, the picked one is selected', (t) async {
      t.view.physicalSize = const Size(400, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final h = await Harness.create(t);
      await t.runAsync(() => DeviceInventoryRepository(h.db).replace('b', 'Vecchio', const [], TrackResolver(const [], const {})));
      final flag = FilterCard(FilterKind.flag, flag: RuleFlagKind.streamOnly);
      final dev = FilterCard(FilterKind.device, field: RuleField.device, text: 'b');
      await h.pump(
        t,
        Scaffold(body: SingleChildScrollView(child: Column(children: [
          FilterCardView(card: flag, onChanged: () {}, onRemove: () {}),
          FilterCardView(card: dev, onChanged: () {}, onRemove: () {}),
        ]))),
        extraOverrides: [trustedDevicesProvider.overrideWith(_Mine.new)],
      );
      await t.pump(const Duration(milliseconds: 300));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.getSemantics(find.text('Solo in streaming')).flagsCollection.isHeader, isTrue);
      final b = t.getSemantics(find.byKey(const ValueKey('device:b')));
      expect(b.label, matches(r'^Telefono\naggiornato il '));
      expect(b.flagsCollection.isSelected, Tristate.isTrue);
      expect(b.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      final a = t.getSemantics(find.byKey(const ValueKey('device:a')));
      expect(a.label, 'Tablet\nnon ancora sincronizzato');
      expect(a.flagsCollection.isSelected, isNot(Tristate.isTrue));
      await h.dispose(t);
    });

    testWidgets('a saved device that is gone is read as «dispositivo sconosciuto»', (t) async {
      final h = await Harness.create(t);
      final dev = FilterCard(FilterKind.device, field: RuleField.device, text: 'gone');
      await h.pump(
        t,
        Scaffold(body: SingleChildScrollView(child: FilterCardView(card: dev, onChanged: () {}, onRemove: () {}))),
        extraOverrides: [trustedDevicesProvider.overrideWith(_Mine.new)],
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(find.bySemanticsLabel(RegExp('^dispositivo sconosciuto\\nnon ancora sincronizzato')), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('Trasloco: roles are buttons with their hint, progress and summary are read as one node', (t) async {
      t.view.physicalSize = const Size(400, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final h = await Harness.create(t);
      await h.pump(t, const MoveRolesScreen());
      for (final n in ['Manda da qui. Questo è il vecchio: i dati e i file partono da qui.', 'Ricevi qui. Questo è il nuovo: aspetta da un altro dispositivo.']) {
        final s = t.getSemantics(find.bySemanticsLabel(n));
        expect(s.flagsCollection.isButton, isTrue, reason: n);
        expect(s.getSemanticsData().hasAction(SemanticsAction.tap), isTrue, reason: n);
      }
      await h.pump(t, const Scaffold(body: MoveProgressView(doneBytes: 25, totalBytes: 100, fileNo: 2, totalFiles: 4)));
      final p = t.getSemantics(find.bySemanticsLabel('Avanzamento del trasloco'));
      expect(p.value, '25%');
      await h.pump(t, const Scaffold(body: MoveSummaryView(tracks: 3, playlists: 1, copied: 3, skipped: 0, issues: [])));
      expect(find.bySemanticsLabel('3 brani, 1 playlist, 3 file copiati, 0 file saltati'), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('Home «N anni fa»: header is read as text, the play button says which period it plays', (t) async {
      t.view.physicalSize = const Size(400, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final h = await Harness.create(t, tracks: 5);
      final tracks = await t.runAsync(() => h.db.select(h.db.tracks).get());
      await h.pump(
        t,
        const SingleChildScrollView(child: HomeBottomRows()),
        extraOverrides: [
          yearAgoProvider.overrideWith((ref, day) async => [YearAgoGroup(1, tracks!), YearAgoGroup(3, tracks)]),
        ],
      );
      await t.pump();
      await t.pump();
      expect(find.bySemanticsLabel('3 anni fa'), findsOneWidget);
      for (final n in ['Riproduci i brani di 1 anno fa', 'Riproduci i brani di 3 anni fa']) {
        final s = t.getSemantics(find.bySemanticsLabel(n));
        expect(s.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      }
      await h.dispose(t);
    });
  });
  // 222.4 (F-705): a text field TalkBack can name before anything is typed. Flutter reads labelText or
  // hintText (probed: both reach the node label, empty or filled); a bare field, or one with only a
  // prefix icon, has nothing, so it needs an enclosing Semantics(label).
  test('every TextField in lib has a labelText, a hintText or a Semantics label', () {
    final call = RegExp(r'\b(TextField|TextFormField)\(');
    final bare = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      for (final m in call.allMatches(src)) {
        var depth = 0, i = m.end - 1;
        do {
          if (src[i] == '(') depth++;
          if (src[i] == ')') depth--;
          i++;
        } while (depth > 0 && i < src.length);
        final body = src.substring(m.start, i);
        final before = src.substring((m.start - 160).clamp(0, m.start), m.start);
        final named = body.contains('labelText:') ||
            body.contains('hintText:') ||
            RegExp(r'searchInputDecoration\([^;]*\bhint:').hasMatch(body) ||
            RegExp(r'Semantics\(\s*(\n\s*)?label:').hasMatch(before);
        if (!named) bare.add('${f.path}:${src.substring(0, m.start).split('\n').length}');
      }
    }
    expect(bare, isEmpty, reason: 'text fields without a name for assistive tech');
  });

  testWidgets('«Avanzate» sliders say the value the label says (F-1406), not their place in the range', (tester) async {
    phone(tester);
    final h = await Harness.create(tester, tracks: 0);
    await h.pump(tester, const Scaffold(body: SingleChildScrollView(child: AdvancedSettingsTiles())));
    final sliders = find.semantics.byAction(SemanticsAction.increase);
    expect(sliders, findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      final title = tester.widget<Text>(find.descendant(of: find.byType(ListTile).at(i), matching: find.byType(Text)).first).data!;
      final shown = RegExp(r'(\d+%)$').firstMatch(title)!.group(1);
      expect(sliders.evaluate().elementAt(i).value, shown);
    }
    await h.dispose(tester);
  });
}

void _ignore(ContinueOutcome _, {required bool sent}) {}

class _Mine extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
        const TrustedDevice(id: 'a', name: 'Tablet', fingerprint: 'AAAA', pairedAt: 1, mine: true),
        const TrustedDevice(id: 'b', name: 'Telefono', fingerprint: 'BBBB', pairedAt: 1, mine: true),
      ]);
}
