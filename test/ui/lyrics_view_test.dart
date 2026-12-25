import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/providers/karaoke_providers.dart';
import 'package:codecore/providers/player_streams.dart' show positionProvider;
import 'package:flutter_riverpod/flutter_riverpod.dart' show Consumer;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_marks_repository.dart';
import 'package:codecore/providers/romanization_ops.dart';
import 'package:codecore/providers/translation_providers.dart';
import 'package:codecore/services/lyrics/romanization_resolver.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/lyrics_panel_host.dart';

const _jaSynced = '[00:01.00]夜の街\n[00:05.00]君の声';

class _FakeTranslation extends LyricsTranslationNotifier {
  @override
  LyricsTranslation? build() => const LyricsTranslation(
    trackId: 1,
    synced: true,
    lines: ['Night town', 'Your voice'],
  );
}

class _FakeOps extends RomanizationOps {
  _FakeOps(super.ref, this.saved, this.log);

  final List<(int, String)> saved;
  final List<String> log;

  @override
  Future<Future<void> Function()?> delete(int id) async {
    log.add('delete $id');
    return () async => log.add('undo $id');
  }

  @override
  Future<Future<void> Function()?> save(int id, String raw) async {
    saved.add((id, raw));
    return () async {};
  }
}

void main() {
  Future<Harness> open(
    WidgetTester tester, {
    String? plain,
    String? synced,
    RomanizationState state = RomanizationState.off,
    List<(int, String)>? saved,
    bool translated = false,
    Map<int, String> manual = const {},
    List<String>? log,
    bool karaoke = false,
    bool bypass = false,
  }) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    if (karaoke) {
      await tester.runAsync(
        () => h.store.writeSettings(h.store.readSettings().copyWith(karaokeOn: true)),
      );
    }
    await tester.runAsync(() async {
      await h.db
          .update(h.db.tracks)
          .write(
            TracksCompanion(
              lyricsPlain: Value(plain),
              lyricsSynced: Value(synced),
            ),
          );
      await h.handler.playQueue([
        QueueId((await h.db.select(h.db.tracks).get()).single.id),
      ], 0);
    });
    // Typed transliterations live in the database now (F-306).
    await tester.runAsync(
      () => TrackMarksRepository(h.db).addMissingRomanizations(manual),
    );
    h.romanization = state;
    await h.pump(
      tester,
      const LyricsPanelHost(),
      extraOverrides: [
        if (karaoke) karaokePillPercentProvider.overrideWithValue(20),
        if (bypass) karaokeBypassProvider.overrideWithValue(true),
        if (translated)
          lyricsTranslationProvider.overrideWith(_FakeTranslation.new),
        romanizationOpsProvider.overrideWith(
          (ref) => _FakeOps(ref, saved ?? [], log ?? []),
        ),
      ],
    );
    await tester.pump(const Duration(milliseconds: 200));
    return h;
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Altro sul testo').first);
    await tester.pumpAndSettle();
  }

  const ready = RomanizationState.ready([
    'yoru no machi',
    'kimi no koe',
  ], RomanizationSource.found);

  // F-1652 (fase 247): the lyrics follow the position only while the app is in the foreground.
  testWidgets('position in the background does no work; in the foreground the line follows', (tester) async {
    final h = await open(tester, synced: _jaSynced);
    List<double> alphas() => [
      for (final w in tester.widgetList<TweenAnimationBuilder<double>>(find.byType(TweenAnimationBuilder<double>))) w.tween.end!,
    ];
    final b = tester.binding;
    b.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    b.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    b.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    h.backend.posC.add(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 500));
    expect(alphas(), isNot(contains(1.0)));
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      b.handleAppLifecycleStateChanged(s);
    }
    h.backend.posC.add(const Duration(seconds: 7));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(alphas(), contains(1.0));
    await h.dispose(tester);
  });

  // Paused: no new position event comes, the held one must do.
  testWidgets('a panel opened while paused highlights and reveals the current line', (tester) async {
    tester.view.physicalSize = const Size(500, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    await tester.runAsync(() async {
      final synced = [for (var i = 0; i < 40; i++) '[00:${i.toString().padLeft(2, '0')}.00]line $i'].join('\n');
      await h.db.update(h.db.tracks).write(TracksCompanion(lyricsSynced: Value(synced)));
      await h.handler.playQueue([QueueId((await h.db.select(h.db.tracks).get()).single.id)], 0);
    });
    final open = ValueNotifier(false);
    addTearDown(open.dispose);
    await h.pump(
      tester,
      Consumer(
        builder: (_, ref, _) {
          ref.watch(positionProvider); // the player already listens
          return ValueListenableBuilder(
            valueListenable: open,
            builder: (_, on, _) => on ? const LyricsPanelHost() : const SizedBox(),
          );
        },
      ),
    );
    h.backend.posC.add(const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 100));
    open.value = true;
    await tester.pumpAndSettle();
    final current = find.text('line 30');
    expect(current.hitTestable(), findsOneWidget);
    expect(tester.widget<Text>(current).style!.color!.a, 1.0);
    await h.dispose(tester);
  });

  testWidgets('lyrics found while paused highlight the current line', (tester) async {
    final h = await open(tester);
    h.backend.posC.add(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(() => h.db.update(h.db.tracks).write(const TracksCompanion(lyricsSynced: Value(_jaSynced))));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(pumpEventQueue);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.text('君の声')).style!.color!.a, 1.0);
    await h.dispose(tester);
  });

  testWidgets('karaoke on: the pill shows the level and reopens the sheet', (
    tester,
  ) async {
    final h = await open(tester, synced: _jaSynced, karaoke: true);
    expect(find.text('Voce 20 %'), findsOneWidget);
    await tester.tap(find.text('Voce 20 %'));
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('karaoke on but bypassed (episode, radio): no pill', (tester) async {
    final h = await open(tester, synced: _jaSynced, karaoke: true, bypass: true);
    expect(find.textContaining('Voce'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('karaoke off: no pill', (tester) async {
    final h = await open(tester, synced: _jaSynced);
    expect(find.textContaining('Voce'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets(
    'synced rows show the transliteration above the translation slot',
    (tester) async {
      final h = await open(tester, synced: _jaSynced, state: ready);
      expect(find.text('夜の街'), findsOneWidget);
      expect(find.text('yoru no machi'), findsOneWidget);
      expect(find.text('kimi no koe'), findsOneWidget);
      // Original, then transliteration, top to bottom.
      expect(
        tester.getTopLeft(find.text('yoru no machi')).dy,
        greaterThan(tester.getTopLeft(find.text('夜の街')).dy),
      );
      await h.dispose(tester);
    },
  );

  testWidgets('transliteration sits between the original and the translation', (
    tester,
  ) async {
    final h = await open(
      tester,
      synced: _jaSynced,
      state: ready,
      translated: true,
    );
    final y = [
      for (final t in ['夜の街', 'yoru no machi', 'Night town'])
        tester.getTopLeft(find.text(t)).dy,
    ];
    expect(y[0], lessThan(y[1]));
    expect(y[1], lessThan(y[2]));
    await h.dispose(tester);
  });

  testWidgets('with the switch off the rows are as before', (tester) async {
    final h = await open(tester, synced: _jaSynced);
    expect(find.text('夜の街'), findsOneWidget);
    expect(find.byKey(const ValueKey('romanized-0')), findsNothing);
    expect(
      find.text('Traslitterazione non disponibile per questo testo'),
      findsNothing,
    );
    await h.dispose(tester);
  });

  testWidgets('plain text becomes line and transliteration pairs', (
    tester,
  ) async {
    final h = await open(
      tester,
      plain: '夜の街\n\n君の声',
      state: const RomanizationState.ready([
        'yoru no machi',
        null,
        'kimi no koe',
      ], RomanizationSource.computed),
    );
    expect(find.text('夜の街'), findsOneWidget);
    expect(find.text('yoru no machi'), findsOneWidget);
    expect(find.text('kimi no koe'), findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('plain text with the switch off is the single selectable text', (
    tester,
  ) async {
    final h = await open(tester, plain: '夜の街\n君の声');
    expect(find.byType(SelectableText), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('unavailable and downloading show their notice', (tester) async {
    var h = await open(
      tester,
      synced: _jaSynced,
      state: RomanizationState.unavailable,
    );
    expect(
      find.text('Traslitterazione non disponibile per questo testo'),
      findsOneWidget,
    );
    await h.dispose(tester);
    h = await open(tester, plain: '你好', state: RomanizationState.downloading);
    expect(find.text('Scarico il dizionario cinese…'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the switch is in the menu only for CJK text', (tester) async {
    var h = await open(tester, plain: 'Hello darkness');
    await openMenu(tester);
    expect(find.text('Traslitterazione'), findsNothing);
    expect(find.text('Modifica traslitterazione'), findsNothing);
    await h.dispose(tester);
    h = await open(tester, synced: _jaSynced, state: ready);
    await openMenu(tester);
    expect(find.text('Traslitterazione'), findsOneWidget);
    expect(find.text('Modifica traslitterazione'), findsOneWidget);
    // Nothing typed by hand yet: no delete entry.
    expect(find.text('Elimina traslitterazione'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('editing the transliteration saves through the ops', (
    tester,
  ) async {
    final saved = <(int, String)>[];
    final h = await open(tester, synced: _jaSynced, state: ready, saved: saved);
    await openMenu(tester);
    await tester.tap(find.text('Modifica traslitterazione'));
    await tester.pumpAndSettle();
    // Starts from what is shown now.
    expect(find.text('yoru no machi\nkimi no koe'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'a\nb');
    await tester.tap(find.byKey(const ValueKey('romanization-save')));
    await tester.pumpAndSettle();
    expect(saved, [(1, 'a\nb')]);
    await h.dispose(tester);
  });

  testWidgets('deleting a typed transliteration can be undone', (tester) async {
    final log = <String>[];
    final h = await open(
      tester,
      synced: _jaSynced,
      state: ready,
      manual: {1: 'a\nb'},
      log: log,
    );
    await openMenu(tester);
    await tester.tap(find.text('Elimina traslitterazione'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600)); // not settle: the snackbar ring animates until it closes
    expect(find.text('Traslitterazione eliminata'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(log, ['delete 1', 'undo 1']);
    await h.dispose(tester);
  });

  testWidgets('the menu switch writes the setting', (tester) async {
    final h = await open(tester, synced: _jaSynced, state: ready);
    expect(h.store.readSettings().romanization, isTrue);
    await openMenu(tester);
    await tester.tap(find.text('Traslitterazione'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(h.store.readSettings().romanization, isFalse);
    await h.dispose(tester);
  });

  testWidgets('the editor starts with one line per shown line', (tester) async {
    final h = await open(
      tester,
      synced: '[00:01.00]夜\n[00:03.00]♪\n[00:05.00]君',
      state: const RomanizationState.ready([
        'yoru',
        null,
        'kimi',
      ], RomanizationSource.found),
    );
    await openMenu(tester);
    await tester.tap(find.text('Modifica traslitterazione'));
    await tester.pumpAndSettle();
    expect(find.text('yoru\n\nkimi'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the transliteration editor asks before discarding changes', (
    tester,
  ) async {
    final h = await open(tester, synced: _jaSynced, state: ready);
    await openMenu(tester);
    await tester.tap(find.text('Modifica traslitterazione'));
    await tester.pumpAndSettle();
    // No changes: leaves at once.
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(find.text('Scartare le modifiche?'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    await openMenu(tester);
    await tester.tap(find.text('Modifica traslitterazione'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'x');
    await tester.pump();
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(find.text('Scartare le modifiche?'), findsOneWidget);
    await tester.tap(find.text('Scarta'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the transliteration editor keeps its field above the keyboard', (
    tester,
  ) async {
    final h = await open(tester, synced: _jaSynced, state: ready);
    await openMenu(tester);
    await tester.tap(find.text('Modifica traslitterazione'));
    tester.view.physicalSize = const Size(500, 700);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byType(TextField));
    final save = tester.getRect(
      find.byKey(const ValueKey('romanization-save')),
    );
    expect(field.height, greaterThan(100));
    expect(save.bottom, lessThanOrEqualTo(400));
    expect(field.bottom, lessThanOrEqualTo(save.top));
    await h.dispose(tester);
  });

  testWidgets('the menu names the transliteration once', (tester) async {
    final h = await open(tester, synced: _jaSynced, state: ready);
    await openMenu(tester);
    expect(find.text('Traslitterazione'), findsOneWidget);
    await h.dispose(tester);
  });

  Color boxOf(WidgetTester t, String line) =>
      t.widget<Material>(find.ancestor(of: find.text(line), matching: find.byType(Material)).first).color!;

  testWidgets('synced lines are centred; only the current one sits on the highlight box', (tester) async {
    final h = await open(tester, synced: _jaSynced);
    h.backend.posC.add(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    for (final line in ['夜の街', '君の声']) {
      expect(tester.getCenter(find.text(line)).dx, closeTo(250, 1));
    }
    expect(boxOf(tester, '君の声').a, 1.0);
    expect(boxOf(tester, '夜の街').a, 0.0);
    await h.dispose(tester);
  });

  testWidgets('plain text: centred, romanization and translation below each line, note in a filled box', (tester) async {
    final h = await open(tester, plain: '夜の街\n君の声', state: ready);
    for (final line in ['夜の街', 'yoru no machi', '君の声']) {
      expect(tester.getCenter(find.text(line)).dx, closeTo(250, 1));
    }
    final note = tester.widget<Container>(
      find.ancestor(of: find.textContaining('non è sincronizzato'), matching: find.byType(Container)).first,
    );
    expect((note.decoration! as BoxDecoration).color, isNotNull);
    await h.dispose(tester);
  });

  testWidgets('song row: 48 dp cover; the menu is labelled «Altro», 48 dp', (tester) async {
    final h = await open(tester, synced: _jaSynced);
    expect(tester.widget<CoverImage>(find.byType(CoverImage)).size, 48);
    final size = tester.getSize(find.widgetWithText(TextButton, 'Altro'));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    await h.dispose(tester);
  });

}
