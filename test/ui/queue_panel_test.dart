import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/providers/stream_providers.dart' show queueOfflineOutProvider;
import 'package:codecore/ui/screens/now_playing/queue_sheet.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:codecore/ui/widgets/equalizer_bars.dart';
import 'package:codecore/ui/widgets/progress_frame.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:audio_service/audio_service.dart' show AudioServiceShuffleMode;
import 'package:drift/drift.dart' show Value;
import 'package:codecore/data/db/app_database.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(pumpEventQueue);
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

/// A queue of [tracks] songs (185 s each) from the first one; [unknown] rows have no duration.
Future<(Harness, List<int>)> _open(
  WidgetTester tester, {
  int tracks = 4,
  List<int> unknown = const [],
  int block = 0,
  Size size = const Size(400, 900),
  double textScale = 1,
  bool offline = false,
  double? width,
  String? album,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: tracks);
  final ids = (await tester.runAsync(() async {
    final ids = [for (final t in await h.db.select(h.db.tracks).get()) t.id];
    for (final i in unknown) {
      await (h.db.update(h.db.tracks)..where((t) => t.id.equals(ids[i]))).write(const TracksCompanion(durationMs: Value(0)));
    }
    if (album != null) await h.db.update(h.db.tracks).write(TracksCompanion(album: Value(album)));
    await h.handler.playQueue([for (final i in ids.take(tracks - block)) QueueId(i)], 0);
    return ids;
  }))!;
  for (final i in ids.skip(tracks - block)) {
    h.handler.addToQueue(QueueId(i));
  }
  await h.pump(
    tester,
    Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: QueueSheet(scrollController: ScrollController())),
      ),
    ),
    textScale: textScale,
    extraOverrides: [if (offline) queueOfflineOutProvider.overrideWith((ref) async => <int>{})],
  );
  await _settle(tester);
  return (h, ids);
}

void main() {
  testWidgets('the reorder handle is 48x48 and a drag from its edge reorders', (tester) async {
    final (h, ids) = await _open(tester);
    final grip = find
        .ancestor(of: find.byIcon(Icons.drag_handle_rounded).first, matching: find.byType(ReorderableDragStartListener))
        .first;
    expect(tester.getSize(grip), const Size(48, 48));
    final g = await tester.startGesture(tester.getTopLeft(grip) + const Offset(2, 2));
    await tester.pump(const Duration(milliseconds: 100));
    await g.moveBy(const Offset(0, 80));
    await tester.pump(const Duration(milliseconds: 100));
    await g.moveBy(const Offset(0, 80));
    await tester.pump(const Duration(milliseconds: 100));
    await g.up();
    await _settle(tester);
    expect(h.handler.queueIds.indexOf(QueueId(ids[1])), greaterThan(1));
    await h.dispose(tester);
  });

  testWidgets('the subtitle is count and total duration, leaving unknown durations out', (tester) async {
    final (h, _) = await _open(tester, unknown: [2]);
    expect(find.text('3 brani, 6 min'), findsOneWidget); // 2 x 185 s
    await h.dispose(tester);
  });

  testWidgets('with no known duration the subtitle is the count only', (tester) async {
    final (h, _) = await _open(tester, unknown: [1, 2, 3]);
    expect(find.text('3 brani'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('every section has the same heading with header semantics; block rows are 1, 2, 3', (tester) async {
    final sem = tester.ensureSemantics();
    final (h, _) = await _open(tester, tracks: 6, block: 3);
    final titles = [for (final s in tester.widgetList<PanelSection>(find.byType(PanelSection))) s.title];
    expect(titles, ['In riproduzione', 'Prossimi in coda', 'Seguono']);
    for (final t in titles) {
      expect(tester.getSemantics(find.text(t)).getSemanticsData().flagsCollection.isHeader, isTrue, reason: t);
    }
    for (final n in ['1', '2', '3']) {
      expect(find.text(n), findsOneWidget);
    }
    sem.dispose();
    await h.dispose(tester);
  });

  testWidgets('at 520 dp numbered and plain rows have the same columns', (tester) async {
    final (h, _) = await _open(tester, tracks: 5, block: 2, size: const Size(900, 900), width: 520, album: 'Disco');
    final rows = find.byType(TrackRow);
    expect(rows, findsNWidgets(5));
    for (var i = 0; i < 5; i++) {
      expect(find.descendant(of: rows.at(i), matching: find.text('Disco')), findsOneWidget, reason: 'row $i');
    }
    await h.dispose(tester);
  });

  testWidgets('the playing row has the equalizer over its cover, still when paused, no frame, its ⋮', (tester) async {
    final (h, _) = await _open(tester);
    final row = find.byType(TrackRow).first;
    Finder inRow(Finder f) => find.descendant(of: row, matching: f);
    expect(tester.widget<EqualizerBars>(inRow(find.byType(EqualizerBars))).playing, isTrue);
    expect(inRow(find.byType(LiveProgressFrame)), findsNothing);
    expect(inRow(find.byIcon(Icons.more_vert_rounded)), findsOneWidget);
    expect(find.byType(EqualizerBars), findsOneWidget);
    await tester.runAsync(h.handler.pause);
    await _settle(tester);
    expect(tester.widget<EqualizerBars>(inRow(find.byType(EqualizerBars))).playing, isFalse);
    await h.dispose(tester);
  });

  testWidgets('a block row is cover, number, title; the queue has no dividers', (tester) async {
    final (h, _) = await _open(tester, tracks: 4, block: 2);
    final row = find.byType(TrackRow).at(1);
    Rect rect(Finder f) => tester.getRect(find.descendant(of: row, matching: f));
    final title = tester.widget<TrackRow>(row).track.title;
    expect(rect(find.byType(CoverImage)).right, lessThan(rect(find.text('1')).left));
    expect(rect(find.text('1')).right, lessThan(rect(find.text(title)).left));
    final line = tester.element(row).cc.separator;
    expect(
      find.descendant(of: find.byType(TrackRow), matching: find.byWidgetPredicate((w) => w is ColoredBox && w.color == line)),
      findsNothing,
    );
    await h.dispose(tester);
  });

  testWidgets('the offline banner is announced', (tester) async {
    final sem = tester.ensureSemantics();
    final (h, _) = await _open(tester, offline: true);
    final banner = find.text('Senza rete: 3 brani su 3 disponibili');
    expect(tester.getSemantics(banner).getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    sem.dispose();
    await h.dispose(tester);
  });

  testWidgets('text at 200 % fits 360x640, with block, banner and actions', (tester) async {
    final (h, _) = await _open(tester, tracks: 6, block: 2, size: const Size(360, 640), textScale: 2, offline: true);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('the total counts the trimmed length', (tester) async {
    final (h, ids) = await _open(tester);
    await tester.runAsync(() => (h.db.update(h.db.tracks)..where((t) => t.id.equals(ids[1])))
        .write(const TracksCompanion(trimStartMs: Value(60000), trimEndMs: Value(120000))));
    await h.pump(tester, Scaffold(body: QueueSheet(scrollController: ScrollController())));
    await h.handler.playQueue([for (final i in ids) QueueId(i)], 0);
    await _settle(tester);
    expect(find.text('3 brani, 7 min'), findsOneWidget); // 60 + 2 x 185 s
    await h.dispose(tester);
  });

  testWidgets('shuffle tags what follows «Casuale»', (tester) async {
    final (h, _) = await _open(tester);
    expect(find.text('Casuale'), findsNothing);
    await tester.runAsync(() => h.handler.setShuffleMode(AudioServiceShuffleMode.all));
    await _settle(tester);
    expect(find.text('Casuale'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('nothing upcoming: no «Svuota», no «0 brani»', (tester) async {
    final (h, _) = await _open(tester, tracks: 1);
    expect(find.text('Svuota'), findsNothing);
    expect(find.textContaining('0 brani'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('without its title (desktop side panel) the queue says «Coda» nowhere', (tester) async {
    final (h, _) = await _open(tester);
    expect(find.text('Coda'), findsOneWidget);
    await h.pump(tester, Scaffold(body: QueueSheet(scrollController: ScrollController(), showTitle: false)));
    await _settle(tester);
    expect(find.text('Coda'), findsNothing);
    await h.dispose(tester);
  });
}
