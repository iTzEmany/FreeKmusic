import 'package:codecore/core/daylist/daylist_filters.dart';
import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/providers/daylist_count_providers.dart';
import 'package:codecore/providers/traits_providers.dart';
import 'package:codecore/ui/screens/daylist/daylist_labels.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/screens/daylist/suitable_songs_screen.dart';
import 'package:codecore/ui/screens/settings/daylist_settings.dart';
import 'package:codecore/ui/widgets/track_row.dart' show LiveTrackRow;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_riverpod/flutter_riverpod.dart' show AsyncData, ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

const _slot = 4; // «Sera»

class _FakeRunner extends TraitsRunnerNotifier {
  var measured = 0;

  @override
  TraitsRunnerState build() => (running: false, manual: false, paused: false, waiting: false);

  @override
  void measureNow() {
    measured++;
    state = (running: true, manual: true, paused: false, waiting: false);
  }
}

typedef _Count = DaylistCount Function(DaylistSlot slot);

DaylistCount _count(
  int suitable, {
  Map<DaylistFilter, int> missing = const {},
  Map<DaylistFilter, int> without = const {},
  Map<DaylistFilter, int> included = const {},
}) =>
    (
      suitable: suitable,
      included: {for (final f in DaylistFilter.values) f: included[f] ?? 0},
      missing: {for (final f in DaylistFilter.values) f: missing[f] ?? 0},
      without: {for (final f in DaylistFilter.values) f: without[f] ?? suitable},
    );

void main() {
  late Harness h;
  late _FakeRunner runner;

  Future<void> open(
    WidgetTester tester, {
    DaylistFilters filters = const DaylistFilters(),
    _Count? count,
    List<int> decades = const [1970, 1980, 2010],
    List<String> langs = const ['en', 'it'],
    MeasureProgress progress = (done: 10, total: 10, unsupported: 0, unreadable: 0),
    Size size = const Size(400, 2600),
    double scale = 1,
    CcColors colors = CcColors.notte,
    DaylistConfig? config,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester);
    runner = _FakeRunner();
    final base = config ?? DaylistConfig.defaults();
    await h.store.writeDaylistConfig(base.withSlot(_slot, base.slots[_slot].copyWith(filters: filters)));
    await h.pump(
      tester,
      const DaylistSlotEditor(_slot),
      textScale: scale,
      colors: colors,
      extraOverrides: [
        daylistCountProvider.overrideWith(
          (ref, slot) => AsyncData((count: (count ?? (_) => _count(312))(slot), songs: const <CountSong>[])),
        ),
        daylistCountLibraryProvider.overrideWith(
          (ref) => Stream.value((songs: const <CountSong>[], decades: decades, langs: langs)),
        ),
        measureProgressProvider.overrideWith((ref) => Stream.value(progress)),
        traitsRunnerProvider.overrideWith(() => runner),
      ],
    );
    await tester.pumpAndSettle();
  }

  DaylistSlot saved() => h.store.readDaylistConfig().slots[_slot];

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('R-406: the buttons move the handles; handles at the ends switch the filter off', (tester) async {
    await open(tester);
    expect(find.text('Tutti'), findsOneWidget);
    await tap(tester, 'daylist-bpm-medium');
    expect((saved().filters.bpmMin, saved().filters.bpmMax), (90, 120));
    expect(find.text('90–120 BPM'), findsOneWidget);
    await tap(tester, 'daylist-bpm-slow');
    expect((saved().filters.bpmMin, saved().filters.bpmMax), (null, 90));
    expect(find.text('fino a 90 BPM'), findsOneWidget);
    await tap(tester, 'daylist-bpm-fast');
    expect(find.text('da 120 BPM'), findsOneWidget);
    await tap(tester, 'daylist-bpm-fast');
    expect(saved().filters.isActive(DaylistFilter.tempo), isFalse);

    // Drag both handles to the ends.
    await tap(tester, 'daylist-bpm-medium');
    final box = tester.getRect(find.byKey(const ValueKey('daylist-bpm')));
    Offset at(int bpm) => Offset(box.left + 24 + (box.width - 48) * (bpm - 60) / 140, box.center.dy);
    await tester.dragFrom(at(90), Offset(-box.width, 0));
    await tester.pumpAndSettle();
    await tester.dragFrom(at(120), Offset(box.width, 0));
    await tester.pumpAndSettle();
    expect(saved().filters.isActive(DaylistFilter.tempo), isFalse);
    await h.dispose(tester);
  });

  testWidgets('R-408, R-409, R-410: decades and languages of the library; one voice that can be switched off', (tester) async {
    await open(tester, filters: const DaylistFilters(langs: {'ja'}, decades: {1960}));
    for (final label in ["'60", "'70", "'80", '2010']) {
      expect(find.widgetWithText(FilterChip, label), findsOneWidget);
    }
    expect(find.widgetWithText(FilterChip, "'90"), findsNothing);
    await tap(tester, 'daylist-decade-1960');
    await tap(tester, 'daylist-decade-1970');
    await tap(tester, 'daylist-decade-2010');
    expect(saved().filters.decades, {1970, 2010});

    await tap(tester, 'daylist-voice-false');
    expect(saved().filters.sung, isFalse);
    await tap(tester, 'daylist-voice-true');
    expect(saved().filters.sung, isTrue);
    await tap(tester, 'daylist-voice-true');
    expect(saved().filters.sung, isNull);

    // Most frequent first; the saved one the library lost is last and can be removed.
    final at = [for (final c in ['en', 'it', 'ja']) tester.getCenter(find.byKey(ValueKey('daylist-lang-$c')))];
    expect(at, [...at]..sort((a, b) => a.dy == b.dy ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy)));
    await tap(tester, 'daylist-lang-ja');
    expect(saved().filters.langs, isEmpty);
    expect(find.byKey(const ValueKey('daylist-lang-ja')), findsNothing);
    await tap(tester, 'daylist-level-0');
    await tap(tester, 'daylist-level-2');
    expect(saved().filters.levels, {0, 2});
    await h.dispose(tester);
  });

  testWidgets('R-411: «Includi» only when the filter keeps songs out, or is on', (tester) async {
    await open(
      tester,
      filters: const DaylistFilters(bpmMax: 90),
      // Of the 4 songs without BPM, 1 lacks the intensity too: only 3 come in.
      count: (s) => s.filters.includeUnknown.contains(DaylistFilter.tempo)
          ? _count(13, included: {DaylistFilter.tempo: 3})
          : _count(10, missing: {DaylistFilter.tempo: 4}),
    );
    expect(find.text('Includi i 4 brani senza BPM'), findsOneWidget);
    expect(find.text('+ 4 senza BPM'), findsOneWidget);
    await tap(tester, 'daylist-include-tempo');
    expect(saved().filters.includeUnknown, {DaylistFilter.tempo});
    expect(find.text('13'), findsOneWidget);
    expect(find.text('Includi i 4 brani senza BPM'), findsOneWidget);
    expect(find.text('compresi 3 senza BPM'), findsOneWidget);
    await h.dispose(tester);

    // Included, but every song without BPM is stopped by something else: nothing to say.
    await open(tester, filters: const DaylistFilters(bpmMax: 90, includeUnknown: {DaylistFilter.tempo}));
    expect(find.textContaining('compres'), findsNothing);
    await h.dispose(tester);

    await open(tester, filters: const DaylistFilters(bpmMax: 90));
    expect(find.byKey(const ValueKey('daylist-include-tempo')), findsNothing);
    expect(find.text('nessuno escluso per dati mancanti'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('R-413: under 15 it says so and removes the filter that recovers most', (tester) async {
    await open(
      tester,
      filters: const DaylistFilters(decades: {1970}, sung: true),
      count: (s) => s.filters.decades.isEmpty
          ? _count(84)
          : _count(6, without: {DaylistFilter.era: 84, DaylistFilter.voice: 9}),
    );
    final error = tester.element(find.byType(DaylistSlotEditor));
    expect(tester.widget<Text>(find.text('6')).style!.color, Theme.of(error).extension<CcColors>()!.error);
    expect(find.textContaining('Troppo pochi: ne servono 15'), findsOneWidget);
    expect(find.text('Senza Epoca: 84'), findsOneWidget);
    await tap(tester, 'daylist-remedy');
    expect(saved().filters.decades, isEmpty);
    expect(saved().filters.sung, isTrue);
    expect(find.text('84'), findsOneWidget);
    expect(find.textContaining('Troppo pochi'), findsNothing);
    await h.dispose(tester);

    await open(tester, filters: const DaylistFilters(sung: true), count: (_) => _count(6));
    expect(find.textContaining('Togliere un solo filtro non basta'), findsOneWidget);
    expect(find.byKey(const ValueKey('daylist-remedy')), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the bar warns at 14 songs, not at 15', (tester) async {
    for (final (n, warns) in const [(15, false), (14, true)]) {
      await open(tester, filters: const DaylistFilters(sung: true), count: (_) => _count(n));
      expect(find.textContaining('Troppo pochi'), warns ? findsOneWidget : findsNothing, reason: '$n');
      await h.dispose(tester);
    }
  });

  testWidgets('R-415: «Misurati 800 di 2400» with «Misura ora», only under tempo or intensity', (tester) async {
    const some = (done: 800, total: 2400, unsupported: 0, unreadable: 0);
    await open(tester, filters: const DaylistFilters(bpmMax: 90), progress: some);
    expect(find.text('Misurati 800 di 2400'), findsOneWidget);
    await tap(tester, 'daylist-measure-now');
    expect(runner.measured, 1);
    expect(find.byKey(const ValueKey('daylist-measure-now')), findsNothing);
    await h.dispose(tester);

    await open(tester, filters: const DaylistFilters(sung: true), progress: some);
    expect(find.textContaining('Misurati'), findsNothing);
    await h.dispose(tester);

    await open(tester, filters: const DaylistFilters(levels: {0}));
    expect(find.textContaining('Misurati'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('R-417: copy takes genres and filters, not hour, share or switch', (tester) async {
    const filters = DaylistFilters(bpmMax: 90, sung: false);
    final base = DaylistConfig.defaults();
    final config = base.withSlot(1, base.slots[1].copyWith(prefer: {'jazz'}, avoid: {'rock'}, filters: filters, enabled: false));
    await open(tester, config: config);
    final before = saved();
    await tap(tester, 'daylist-copy');
    expect(find.byKey(const ValueKey('daylist-copy-$_slot')), findsNothing);
    expect(find.textContaining('fino a 90 BPM · strumentale · fascia spenta'), findsOneWidget);
    await tap(tester, 'daylist-copy-1');
    final after = saved();
    expect(after.prefer, {'jazz'});
    expect(after.avoid, {'rock'});
    expect(after.filters, filters);
    expect((after.startHour, after.sharePercent, after.enabled), (before.startHour, before.sharePercent, before.enabled));
    await h.dispose(tester);
  });

  testWidgets('the number opens the suitable songs', (tester) async {
    await open(tester);
    await tap(tester, 'daylist-count');
    expect(find.byType(SuitableSongsScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('R-441: named handles with 5 BPM steps, arrows, announced number, chosen chips, 48 dp', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, filters: const DaylistFilters(levels: {1}));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Ritmo minimo')),
      isSemantics(isSlider: true, value: 'nessun limite', increasedValue: '65 BPM', hasIncreaseAction: true),
    );
    tester.semantics.increase(find.semantics.byLabel('Ritmo minimo'));
    await tester.pumpAndSettle();
    expect(saved().filters.bpmMin, 65);
    tester.semantics.decrease(find.semantics.byLabel('Ritmo massimo'));
    await tester.pumpAndSettle();
    expect(saved().filters.bpmMax, 195);

    // The keyboard: Tab to the first handle, then the arrow.
    bool onSlider() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<RangeSlider>() != null;
    for (var i = 0; i < 40 && !onSlider(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(onSlider(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect((saved().filters.bpmMin, saved().filters.bpmMax), (70, 195));

    expect(
      tester.getSemantics(find.byKey(const ValueKey('daylist-count'))),
      isSemantics(isLiveRegion: true, isButton: true, label: '312 brani adatti, nessuno escluso per dati mancanti'),
    );
    expect(tester.getSemantics(find.byKey(const ValueKey('daylist-level-1'))), isSemantics(isSelected: true));
    expect(tester.getSemantics(find.byKey(const ValueKey('daylist-level-0'))), isSemantics(isSelected: false));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
    await h.dispose(tester);
  });

  for (final width in const [360.0, 1440.0]) {
    for (final scale in const [1.0, 2.0]) {
      for (final (theme, colors) in [('dark', CcColors.notte), ('light', CcColors.chiaro)]) {
        testWidgets('layout $width scale $scale $theme: no cuts, the bar under the content', (tester) async {
          await open(
            tester,
            filters: const DaylistFilters(bpmMax: 120, levels: {0, 1}, decades: {1970}, sung: true, langs: {'it'}),
            count: (_) => _count(6, missing: {DaylistFilter.tempo: 120}, without: {DaylistFilter.era: 84}),
            progress: (done: 800, total: 2400, unsupported: 0, unreadable: 0),
            size: Size(width, 800),
            scale: scale,
            colors: colors,
          );
          final list = find.byType(Scrollable).first;
          final title = find.byKey(const ValueKey('daylist-editor-switch'));
          if (width > 1000 && scale == 1) {
            expect(tester.getRect(find.text('Misurati 800 di 2400')).left, greaterThan(tester.getRect(title).right - 1));
          }
          // To the end: the last row stays above the bar.
          await tester.scrollUntilVisible(find.byKey(const ValueKey('daylist-reset-slot')), 200, scrollable: list);
          await tester.drag(list, const Offset(0, -5000));
          await tester.pumpAndSettle();
          expect(tester.getRect(list).bottom, lessThanOrEqualTo(tester.getRect(find.byKey(const ValueKey('daylist-count'))).top));
          expect(tester.takeException(), isNull);
          await h.dispose(tester);
        });
      }
    }
  }

  group('suitable songs', () {
    const known = (bpm: 70.6, level: 0, year: 1977, sung: true, langs: ['it']);
    const nothing = (bpm: null, level: null, year: null, sung: null, langs: <String>[]);

    Future<void> openList(WidgetTester tester, int tracks, {int? shown, Size size = const Size(400, 2600), double scale = 1}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      h = await Harness.create(tester, tracks: tracks);
      final ids = [for (final t in (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!) t.id];
      final songs = <CountSong>[
        for (final (i, id) in ids.take(shown ?? tracks).indexed)
          (id: id, key: '$id', taste: const [], tags: const ['soul'], pick: null, sound: i == 1 ? nothing : known),
      ];
      await h.pump(
        tester,
        const SuitableSongsScreen(_slot),
        textScale: scale,
        extraOverrides: [
          daylistCountProvider.overrideWith((ref, slot) => AsyncData((count: _count(songs.length), songs: [...songs]))),
        ],
      );
      await tester.pumpAndSettle();
    }

    String data(WidgetTester tester, int i) =>
        tester.widgetList<Text>(find.byWidgetPredicate((w) => w.key.toString().contains('daylist-song-data-'))).elementAt(i).data!;

    testWidgets('R-414: 20 songs, 20 rows with their data; the unknown is absent; the row opens the song menu', (tester) async {
      await openList(tester, 20);
      expect(find.text('20 brani adatti'), findsOneWidget);
      expect(find.byType(LiveTrackRow), findsNWidgets(20));
      expect(find.text('Artist, Soul'), findsNothing);
      expect(find.textContaining('Soul'), findsNWidgets(20));
      expect(data(tester, 0), '71 BPM · bassa · 1977 · cantato · italiano');
      expect(data(tester, 1), '');
      await tester.tap(find.byTooltip('Altre azioni').first);
      await tester.pumpAndSettle();
      expect(find.text('Aggiungi in coda'), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('with 2500 songs only the visible rows are built', (tester) async {
      await openList(tester, 2500, size: const Size(400, 800));
      expect(find.byType(LiveTrackRow, skipOffstage: false).evaluate().length, lessThan(20));
      await h.dispose(tester);
    });

    testWidgets('a second count keeps the rows and the scroll position', (tester) async {
      await openList(tester, 40, size: const Size(400, 800));
      final list = find.byType(Scrollable).first;
      await tester.drag(list, const Offset(0, -900));
      await tester.pumpAndSettle();
      final at = tester.state<ScrollableState>(list).position.pixels;
      expect(at, greaterThan(0));
      final c = ProviderScope.containerOf(tester.element(find.byType(SuitableSongsScreen)));
      // What a re-read of the library does: the count is new, the rows are read again.
      c.invalidate(daylistCountProvider);
      for (var i = 0; i < 4; i++) {
        await tester.pump();
        expect(find.byType(LiveTrackRow), findsWidgets);
      }
      await tester.pumpAndSettle();
      expect(tester.state<ScrollableState>(list).position.pixels, at);
      await h.dispose(tester);
    });

    testWidgets('no suitable songs: said in words', (tester) async {
      await openList(tester, 3, shown: 0);
      expect(find.text('Nessun brano adatto'), findsOneWidget);
      expect(find.byType(LiveTrackRow), findsNothing);
      await h.dispose(tester);
    });

    for (final width in const [360.0, 1440.0]) {
      testWidgets('layout $width at scale 2: the data stays under its own row', (tester) async {
        await openList(tester, 3, size: Size(width, 800), scale: 2);
        final data = tester.getRect(find.byWidgetPredicate((w) => w.key.toString().contains('daylist-song-data-')).first);
        final rows = find.byType(LiveTrackRow);
        expect(data.top, greaterThanOrEqualTo(tester.getRect(rows.at(0)).bottom));
        expect(data.bottom, lessThanOrEqualTo(tester.getRect(rows.at(1)).top));
        expect(tester.takeException(), isNull);
        await h.dispose(tester);
      });
    }
  });

  testWidgets('on a desktop the editor content starts under its title', (tester) async {
    debugIsDesktopOverride = true;
    addTearDown(() => debugIsDesktopOverride = null);
    await open(tester, size: const Size(1440, 900));
    expect(tester.getRect(find.byKey(const ValueKey('daylist-editor-switch'))).left, 0);
    await h.dispose(tester);
    debugIsDesktopOverride = null;
  });

  test('R-418: the filters in one line', () async {
    final l = await AppLocalizations.delegate.load(const Locale('it'));
    expect(daylistFiltersText(l, const DaylistFilters()), isNull);
    expect(
      daylistFiltersText(l, const DaylistFilters(bpmMin: 60, bpmMax: 90, decades: {1970}, langs: {'it'})),
      '60–90 BPM · anni \'70 · italiano',
    );
    expect(
      daylistFiltersText(l, const DaylistFilters(bpmMax: 120, levels: {1, 0}, decades: {1980, 1970}, sung: false)),
      "fino a 120 BPM · intensità bassa e media · anni '70 e '80 · strumentale",
    );
    expect(daylistFiltersText(l, const DaylistFilters(bpmMin: 120)), 'da 120 BPM');
  });
}
