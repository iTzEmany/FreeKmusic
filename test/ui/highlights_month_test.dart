import 'package:codecore/core/clock.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/providers/artist_photo_providers.dart';
import 'package:codecore/providers/history_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/services/covers/artist_photo_service.dart';
import 'package:codecore/services/net/web_client.dart';
import 'package:codecore/ui/screens/home/highlights_month.dart';
import 'package:codecore/ui/screens/stats/stats_screen.dart';
import 'package:codecore/ui/widgets/artist_avatar.dart';
import 'package:codecore/ui/widgets/ranking/artist_hero.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

/// Records the colour of every rounded rectangle drawn.
class _Rec implements Canvas {
  final colors = <Color>[];
  @override
  void drawRRect(RRect rrect, Paint paint) => colors.add(paint.color);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

void main() {
  late Harness h;
  setUp(() => nowMsOverride = null);
  tearDown(() => nowMsOverride = null);

  /// [now] is the app clock; this month gets [plays] ten-minute listens (on its
  /// 1st at noon), last month one listen of [lastMs] (on its
  /// 1st, inside every compared stretch) and one of [lateMs] on its 25th.
  Future<void> open(
    WidgetTester tester, {
    required int plays,
    int lastMs = 0,
    int listenMs = 10 * 60000,
    int lateMs = 0,
    DateTime? at,
    List<Override> overrides = const [],
  }) async {
    final now = at ?? DateTime(2026, 12, 15, 9);
    nowMsOverride = () => now.millisecondsSinceEpoch;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 3);
    final tracks = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    final repo = PlayHistoryRepository(h.db);
    final first = DateTime(now.year, now.month, 1, 12);
    await tester.runAsync(() async {
      for (var i = 0; i < plays; i++) {
        await repo.start(tracks[i % 3].id, first.add(Duration(minutes: i)).millisecondsSinceEpoch, msPlayed: listenMs);
      }
      if (lastMs > 0) {
        await repo.start(tracks[0].id, DateTime(now.year, now.month - 1, 1, 12).millisecondsSinceEpoch, msPlayed: lastMs);
      }
      if (lateMs > 0) {
        await repo.start(tracks[1].id, DateTime(now.year, now.month - 1, 25, 12).millisecondsSinceEpoch, msPlayed: lateMs);
      }
    });
    await h.pump(tester, const Column(children: [HighlightsMonth(), HighlightsArtist()]), extraOverrides: overrides);
    final c = ProviderScope.containerOf(tester.element(find.byType(Column).first));
    await pumpUntil(tester, () => c.read(monthPlaysProvider).hasValue);
    if (plays >= 10) {
      await pumpUntil(
        tester,
        () => c.read(periodStatsProvider((year: false, y: now.year, m: now.month))).hasValue,
      );
    }
    await tester.pump();
  }

  testWidgets('big number, bars, delta text and one spoken sentence', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, plays: 12, lastMs: 20 * 60000);
    expect(find.text('2 h 0 min'), findsOneWidget);
    expect(find.text('1 h 40 min in più rispetto a 1–15 novembre'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is DayBarsPainter), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Questo mese hai ascoltato 2 h 0 min, 1 h 40 min in più rispetto a 1–15 novembre. Giorno più lungo: 1 dic, 2 h 0 min',
      ),
      findsOneWidget,
    );
    expect(find.text('Artista del mese'), findsOneWidget);
    await tester.tap(find.text('2 h 0 min'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(StatsScreen), findsOneWidget);
    await h.dispose(tester);
    handle.dispose();
  });

  testWidgets('less than last month: the delta says «in meno»', (tester) async {
    await open(tester, plays: 12, lastMs: 300 * 60000);
    expect(find.text('3 h 0 min in meno rispetto a 1–15 novembre'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a difference under one minute shows no delta line', (tester) async {
    await open(tester, plays: 12, lastMs: 120 * 60000 + 30000);
    expect(find.textContaining('rispetto a'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the 1st before noon: the month is still this one, it compares with 1 December', (tester) async {
    await open(tester, plays: 12, lastMs: 20 * 60000, at: DateTime(2027, 1, 1, 0, 30));
    expect(find.text('2 h 0 min'), findsOneWidget);
    expect(find.text('1 h 40 min in più rispetto a 1 dicembre'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('month end: 31 December 23:59 still counts the month', (tester) async {
    await open(tester, plays: 12, lastMs: 20 * 60000, at: DateTime(2026, 12, 31, 23, 59));
    expect(find.text('2 h 0 min'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('mid-month delta equals the statistics comparison', (tester) async {
    await open(tester, plays: 12, lastMs: 20 * 60000, lateMs: 300 * 60000);
    expect(find.text('1 h 40 min in più rispetto a 1–15 novembre'), findsOneWidget);
    await h.dispose(tester);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('a face in the portrait stays above the name at text $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, plays: 12);
      final card = tester.getRect(find.byType(ArtistHero));
      final picture = tester.widget<ArtistPicture>(find.byType(ArtistPicture));
      final item = tester.widget<ArtistHero>(find.byType(ArtistHero)).item;
      // A square portrait covering the card, its eyes at 38 % of it.
      final eyes = card.top - (card.width - card.height) * (picture.alignment.y + 1) / 2 + card.width * 0.38;
      final name = tester.getTopLeft(find.descendant(of: find.byType(ArtistHero), matching: find.text(item.name!))).dy;
      expect(eyes, inInclusiveRange(card.top + 16, name - 8));
      await h.dispose(tester);
    });
  }

  testWidgets('Home asks for the photo of the artist it shows, and only that one', (tester) async {
    final asked = <String>[];
    final file = tempFileFn('artist_photos.json');
    await open(
      tester,
      plays: 12,
      overrides: [
        artistPhotoServiceProvider.overrideWith((ref) => ArtistPhotoService(
          covers: ref.watch(coverStoreProvider),
          web: ref.watch(webClientProvider),
          limiter: RateLimiter(minGap: Duration.zero),
          search: (_) async => null,
          known: (name) async {
            asked.add(name);
            return null;
          },
          allowed: () async => true,
          liveKeys: () async => const {},
          file: file,
        )),
      ],
    );
    await pumpUntil(tester, () => asked.isNotEmpty);
    expect(asked, [tester.widget<ArtistHero>(find.byType(ArtistHero)).item.name]);
    await h.dispose(tester);
  });

  testWidgets('under ten listens the block is not there', (tester) async {
    await open(tester, plays: 9);
    expect(find.text('Il tuo mese'), findsNothing);
    expect(find.byType(ArtistHero), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('mockup A: header month, caption, longest-day fact, plays line, the month artist in a small hero', (tester) async {
    await open(tester, plays: 12, lastMs: 20 * 60000);
    expect(find.text('Il tuo mese  Dicembre', findRichText: true), findsOneWidget);
    expect(find.text('ascoltati finora'), findsOneWidget);
    expect(find.text('Giorno più lungo: 1 dic, 2 h 0 min', findRichText: true), findsOneWidget);
    expect(find.text('1 dic'), findsOneWidget);
    expect(find.text('31 dic'), findsOneWidget);
    expect(find.text('12 ascolti'), findsOneWidget);
    expect(tester.widget<ArtistHero>(find.byType(ArtistHero)).small, isTrue);
    expect(tester.getSize(find.byType(ArtistHero)).height, 132);
    await h.dispose(tester);
  });

  testWidgets('a month with ten listens but no time played: no fact line, no crash', (tester) async {
    await open(tester, plays: 12, listenMs: 0);
    expect(find.textContaining('Il tuo mese', findRichText: true), findsOneWidget);
    expect(find.textContaining('Giorno più lungo', findRichText: true), findsNothing);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('320 dp wide at text scale 2.0: no overflow', (tester) async {
    await open(tester, plays: 12, lastMs: 20 * 60000);
    tester.view.physicalSize = const Size(320, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('a tap on the artist opens the statistics, twice still one page', (tester) async {
    await open(tester, plays: 12);
    await tester.tap(find.byType(ArtistHero));
    await tester.tap(find.byType(ArtistHero), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(StatsScreen, skipOffstage: false), findsOneWidget);
    await h.dispose(tester);
  });

  group('DayBarsPainter bars', () {
    const size = Size(300, 72);
    DayBarsPainter p(List<int> ms) => DayBarsPainter(ms, const Color(0xFF000000), const Color(0xFFFFFFFF), const Color(0xFFFF0000));

    test('heights are proportional to the time, the longest fills the height', () {
      final r = p([10, 5, 20]).bars(size);
      expect(r[2].height, 72);
      expect(r[0].height, 36);
      expect(r[1].height, 18);
      expect(r.every((b) => b.bottom == 72), isTrue);
    });

    test('an empty day is a 4 dp stub, also when the whole month is empty', () {
      expect(p([0, 10]).bars(size)[0].height, 4);
      expect(p([0, 0, 0]).bars(size).map((b) => b.height), everyElement(4));
    });

    test('the peak day is painted in the peak colour, the others in the bar colour', () {
      final canvas = _Rec();
      p([10, 20, 5, 0, 20]).paint(canvas, size);
      expect(canvas.colors, [
        const Color(0xFF000000),
        const Color(0xFFFF0000),
        const Color(0xFF000000),
        const Color(0xFFFFFFFF),
        const Color(0xFF000000), // a tie: only the first is the peak
      ]);
    });

    for (final days in [28, 30, 31]) {
      test('$days days: one bar each, edge to edge', () {
        final r = p([for (var i = 0; i < days; i++) i + 1]).bars(size);
        expect(r, hasLength(days));
        expect(r.first.left, 0);
        expect(r.last.right, closeTo(300, 0.001));
      });
    }
  });
}
