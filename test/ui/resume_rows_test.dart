import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show PlayContext;
import 'package:codecore/providers/radio_providers.dart';
import 'package:codecore/ui/screens/home/resume_rows.dart';
import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/resume_card.dart';
import '../support/app_harness.dart';

/// Radio taps go to the controller: a spy keeps them off the audio engine.
class _RadioSpy implements PlayerController {
  final played = <(List<String>, int, PlayContext?)>[];
  @override
  Future<void> playStations(
    List<RadioStation> stations,
    int index, {
    PlayContext? context,
  }) async => played.add(([for (final s in stations) s.name], index, context));
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 150)),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  Future<Harness> openResume(
    WidgetTester tester, {
    List<Override> extra = const [],
  }) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await tester.runAsync(
      () => (h.db.update(h.db.tracks)..where((t) => t.title.equals('Song 2')))
          .write(
            const TracksCompanion(
              resumePositionMs: Value(60000),
              lastPlayedAt: Value(1000),
            ),
          ),
    );
    await h.pump(
      tester,
      const SingleChildScrollView(child: ResumeList()),
      extraOverrides: extra,
    );
    await _settle(tester);
    return h;
  }

  testWidgets(
    'a track left in the middle restarts from its own row at the saved point',
    (tester) async {
      final h = await openResume(tester);
      final id = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!
          .firstWhere((t) => t.title == 'Song 2')
          .id;
      await tester.tap(resumeCard('resume-track'));
      await _settle(tester);
      expect(h.handler.queueIds, [id]);
      expect(h.handler.currentIndex, 0);
      // The handler resumes 5 s before the saved 60 s.
      expect(h.backend.seeks.last, const Duration(seconds: 55));
      await h.dispose(tester);
    },
  );

  testWidgets('every item shows its title and type, read once by the semantics', (
    tester,
  ) async {
    final sem = tester.ensureSemantics();
    final h = await openResume(tester);
    expect(find.text('Song 2'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Album \d$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'Album \d')), findsOneWidget);
    await h.dispose(tester);
    sem.dispose();
  });

  testWidgets('the bar of a track left in the middle shows the elapsed fraction', (
    tester,
  ) async {
    final h = await openResume(tester);
    final track = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!
        .firstWhere((t) => t.title == 'Song 2');
    final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, closeTo(60000 / track.durationMs, 1e-9));
    await h.dispose(tester);
  });

  testWidgets('no overflow at text 2.0', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await openResume(tester);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('the album tile opens that album', (tester) async {
    final h = await openResume(tester);
    await tester.tap(resumeCard('resume-album'));
    await _settle(tester);
    expect(find.byType(AlbumDetailScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the radio tile plays that station from index 0', (tester) async {
    final spy = _RadioSpy();
    final h = await openResume(
      tester,
      extra: [
        playerControllerProvider.overrideWithValue(spy),
        savedRadiosProvider.overrideWith(
          (ref) => Stream.value([
            SavedRadio(
              stationId: 's',
              name: 'Radio X',
              streamUrl: 'u',
              homepage: '',
              faviconUrl: '',
              countryCode: '',
              state: '',
              tags: '',
              codec: '',
              bitrate: 0,
              hls: false,
              position: 0,
              addedAt: 1,
              lastPlayedAt: 5,
              unreachable: false,
            ),
          ]),
        ),
      ],
    );
    final row = find.descendant(of: find.byType(ResumeList), matching: find.byType(Scrollable));
    final scroll = tester.state<ScrollableState>(row).position;
    scroll.jumpTo(scroll.maxScrollExtent);
    await _settle(tester);
    await tester.tap(resumeCard('resume-radio'));
    await _settle(tester);
    expect(spy.played, hasLength(1));
    expect(spy.played.single.$1, ['Radio X']);
    expect(spy.played.single.$2, 0);
    expect(spy.played.single.$3?.kind, PlayContextKind.radio);
    await h.dispose(tester);
  });
}
