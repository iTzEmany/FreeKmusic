import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show PlayContext;
import 'package:codecore/providers/selection_providers.dart';
import 'package:codecore/ui/screens/memory/format_tracks_screen.dart';
import 'package:codecore/ui/screens/memory/memory_screen.dart';
import 'package:codecore/ui/widgets/track_row.dart' show LiveTrackRow;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/memory_fakes.dart';

class _Spy implements PlayerController {
  final played = <(List<int>, int)>[];
  @override
  Future<void> playFromList(
    List<Track> snapshot,
    int index, {
    PlayContext? context,
    Object? listKey,
  }) async => played.add(([for (final t in snapshot) t.id], index));
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(pumpEventQueue);
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  testWidgets('MP3 row opens the list with the row count; search filters; tap plays', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await tester.runAsync(() => seedMemory(h.db));
    final spy = _Spy();
    await h.pump(
      tester,
      const MemoryScreen(),
      extraOverrides: [
        ...memoryOverrides(FakeMemoryActions(), null),
        playerControllerProvider.overrideWithValue(spy),
      ],
    );
    await _settle(tester);
    await tester.tap(find.text('Formati'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('MP3'));
    await _settle(tester);
    // The same «6 brani» as the Memoria row.
    expect(find.text('MP3 (6 brani)'), findsOneWidget);
    expect(find.byType(FormatTracksScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Heavy 3');
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LiveTrackRow), findsOneWidget);
    expect(find.text('Heavy 4'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Nessun risultato'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Heavy 2'));
    await tester.pump();
    expect(spy.played.single.$1.length, 6);
    expect(spy.played.single.$2, spy.played.single.$1.indexOf(
      (await tester.runAsync(() => (h.db.select(h.db.tracks)..where((t) => t.title.equals('Heavy 2'))).getSingle()))!.id,
    ));
    await h.dispose(tester);
  });

  testWidgets('long press selects tracks of the format', (tester) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 3);
    await h.pump(tester, const FormatTracksScreen(format: 'mp3'));
    await _settle(tester);
    expect(find.text('MP3 (3 brani)'), findsOneWidget);
    await tester.longPress(find.text('Song 0'));
    await tester.pump();
    await tester.tap(find.text('Song 1'));
    await tester.pump();
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
    expect(c.read(selectionProvider(SelectionKey.formatOf('mp3'))).count, 2);
    await h.dispose(tester);
  });

  testWidgets('a format with no tracks left says so, and an empty format is «sconosciuto»', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(tester, const FormatTracksScreen(format: ''));
    await _settle(tester);
    expect(find.text('Formato sconosciuto (0 brani)'), findsOneWidget);
    expect(find.text('Nessun brano in questo formato'), findsOneWidget);
    expect(find.text('Nessun risultato'), findsNothing);
    await h.dispose(tester);
  });
}
