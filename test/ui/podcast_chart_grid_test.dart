// Fase 266 (266.5): the numbered grid of «Nel mondo».
import 'dart:async';

import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/providers/podcast_discover_providers.dart';
import 'package:codecore/services/podcast/apple_podcasts.dart';
import 'package:codecore/services/podcast/podcast_world_chart.dart';
import 'package:codecore/ui/screens/podcast/podcast_category_screen.dart';
import 'package:codecore/ui/screens/podcast/podcast_chart_grid.dart';
import 'package:codecore/ui/widgets/cc_app_bar.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

WorldChart _chart(List<int> ids, {int countries = 1, bool done = false}) => WorldChart(
  entries: [for (final i in ids) PodcastChartEntry(appleId: '$i', name: 'Show $i', author: 'Autore $i')],
  countries: countries,
  done: done,
  oldest: done ? DateTime(2026, 12, 19, 18, 20) : null,
);

void main() {
  late Harness h;
  late StreamController<WorldChart> charts;

  Future<void> open(WidgetTester tester, {double textScale = 1, Size size = const Size(400, 900)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    charts = StreamController<WorldChart>();
    addTearDown(charts.close);
    await h.pump(
      tester,
      const Scaffold(body: PodcastChartView()),
      textScale: textScale,
      extraOverrides: [
        podcastWorldChartProvider.overrideWith((ref) => charts.stream),
        podcastGenresProvider.overrideWith((ref) async => const [PodcastGenre('1303', 'Comedy'), PodcastGenre('1314', 'Religion')]),
      ],
    );
  }

  Future<void> send(WidgetTester tester, WorldChart chart) async {
    charts.add(chart);
    await pumpUntil(tester, () => find.byKey(ValueKey('listing-apple-${chart.entries.first.appleId}')).evaluate().isNotEmpty);
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// The ids in the order of their numbers.
  List<String> order(WidgetTester tester, int count) {
    final places = <(double, double, String)>[];
    for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('listing-')).evaluate()) {
      final at = tester.getTopLeft(find.byKey(e.widget.key!));
      places.add((at.dy, at.dx, (e.widget.key! as ValueKey<String>).value.split('-').last));
    }
    places.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    return [for (final p in places.take(count)) p.$3];
  }

  testWidgets('the list shows after the first country and follows each one, until it is scrolled', (tester) async {
    await open(tester);
    expect(find.text('Raccolta da 0 di 10 paesi'), findsOneWidget);
    await send(tester, _chart([1, 2, 3, 4]));
    expect(find.text('Raccolta da 1 di 10 paesi'), findsOneWidget);
    await send(tester, _chart([4, 3, 2, 1], countries: 2));
    expect(order(tester, 4), ['4', '3', '2', '1']);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -60));
    await tester.pump(const Duration(seconds: 1));
    charts.add(_chart([9, 1, 2, 3, 4], countries: 3));
    await pumpUntil(tester, () => find.text('Raccolta da 3 di 10 paesi', skipOffstage: false).evaluate().isNotEmpty);
    expect(order(tester, 4), ['4', '3', '2', '1'], reason: 'frozen at the scroll, the new show goes last');

    charts.add(_chart([9, 1, 2, 3, 4], countries: 10, done: true));
    await pumpUntil(tester, () => find.textContaining('Raccolta da 10 paesi', skipOffstage: false).evaluate().isNotEmpty);
    expect(order(tester, 4), ['9', '1', '2', '3'], reason: 'the collection ended');
    await h.dispose(tester);
  });

  testWidgets('ten places, «Mostra altri» adds ten and keeps the order', (tester) async {
    await open(tester, size: const Size(400, 3000));
    final ids = [for (var i = 1; i <= 25; i++) i];
    await send(tester, _chart(ids));
    expect(find.text('Show 10'), findsOneWidget);
    expect(find.text('Show 11'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('podcast-more')));
    await tester.pump();
    expect(find.text('Show 20'), findsOneWidget);
    expect(find.text('Show 21'), findsNothing);
    expect(find.text('Mostra altri 5'), findsOneWidget);
    charts.add(_chart(ids.reversed.toList(), countries: 2));
    await pumpUntil(tester, () => find.text('Raccolta da 2 di 10 paesi').evaluate().isNotEmpty);
    expect(order(tester, 3), ['1', '2', '3']);
    await h.dispose(tester);
  });

  testWidgets('the date stays at the end, and a short collection offers «Riprova»', (tester) async {
    await open(tester);
    await send(tester, _chart([1, 2], countries: 7, done: true));
    expect(find.textContaining('Raccolta da 7 paesi, aggiornata 19'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Riprova'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a store that does not answer: the error with «Riprova»', (tester) async {
    await open(tester);
    charts.addError(const PodcastException(PodcastErrorKind.offline, 'world chart'));
    await pumpUntil(tester, () => find.text('Riprova').evaluate().isNotEmpty);
    expect(find.textContaining('La classifica non risponde'), findsOneWidget);
    await h.dispose(tester);
  });

  for (final (size, columns, scale) in const [(Size(400, 900), 3, 1.0), (Size(1136, 900), 6, 1.0), (Size(360, 800), 2, 2.0)]) {
    testWidgets('$size x$scale: $columns columns, no overflow, cells at least 48 dp', (tester) async {
      await open(tester, size: size, textScale: scale);
      await send(tester, _chart([for (var i = 1; i <= 25; i++) i], countries: 10, done: true));
      final width = tester.getSize(find.byKey(const ValueKey('listing-apple-2'), skipOffstage: false)).width;
      expect(width, closeTo((size.width - 32 - 12 * (columns - 1)) / columns, 8));
      expect(width, greaterThanOrEqualTo(48));
      for (var i = 0; i < 8; i++) {
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
    });
  }

  testWidgets('a scroll while «Nel mondo» loads does not keep the order of the country seen before', (tester) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    final worlds = <StreamController<WorldChart>>[];
    await h.pump(tester, const Scaffold(body: PodcastChartView()), extraOverrides: [
      podcastWorldChartProvider.overrideWith((ref) {
        final c = StreamController<WorldChart>();
        worlds.add(c);
        ref.onDispose(() => unawaited(c.close()));
        return c.stream;
      }),
      podcastChartProvider.overrideWith((ref, genre) async => [
        for (final i in [1, 2, 3]) PodcastListing.chart(PodcastChartEntry(appleId: '$i', name: 'Show $i')),
      ]),
      podcastGenresProvider.overrideWith((ref) async => const []),
    ]);
    await tester.tap(find.byKey(const ValueKey('podcast-country-US')));
    await pumpUntil(tester, () => find.byKey(const ValueKey('listing-apple-3')).evaluate().isNotEmpty,
        step: const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('podcast-country-world')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Raccolta da 0 di 10 paesi'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -40));
    await tester.pump(const Duration(seconds: 1));
    worlds.last.add(_chart([3, 2, 1]));
    await pumpUntil(tester, () => find.text('Raccolta da 1 di 10 paesi', skipOffstage: false).evaluate().isNotEmpty);
    await tester.pump(const Duration(milliseconds: 300));
    expect(order(tester, 3), ['3', '2', '1']);
    await h.dispose(tester);
  });

  testWidgets('a category page: page title, and «Riprova» shows loading and asks once', (tester) async {
    h = await Harness.create(tester, tracks: 1);
    final gate = Completer<List<PodcastListing>>();
    var asked = 0;
    await h.pump(tester, const PodcastCategoryScreen(genre: PodcastGenre('1303', 'Comedy')), extraOverrides: [
      podcastChartProvider.overrideWith((ref, genre) async {
        if (asked++ == 0) throw const PodcastException(PodcastErrorKind.offline, 'chart');
        return gate.future;
      }),
    ]);
    expect(find.byType(CcAppBar), findsOneWidget);
    await pumpUntil(tester, () => find.text('Riprova').evaluate().isNotEmpty, step: const Duration(milliseconds: 100));
    await tester.tap(find.text('Riprova'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Riprova'), findsNothing);
    expect(find.byType(Skeleton), findsOneWidget);
    expect(asked, 2);
    gate.complete(const []);
    await tester.pump(const Duration(milliseconds: 100));
    await h.dispose(tester);
  });

  testWidgets('categories that failed have «Riprova», and it asks again', (tester) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    var asked = 0;
    final logged = <String>[];
    final print = debugPrint;
    debugPrint = (m, {wrapWidth}) => logged.add(m ?? '');
    addTearDown(() => debugPrint = print);
    await h.pump(tester, const Scaffold(body: PodcastChartView()), extraOverrides: [
      podcastWorldChartProvider.overrideWith((ref) => Stream.value(_chart([1], countries: 10, done: true))),
      podcastGenresProvider.overrideWith((ref) async {
        if (asked++ == 0) throw StateError('no genres');
        return const [PodcastGenre('1303', 'Comedy')];
      }),
    ]);
    final retry = find.byKey(const ValueKey('podcast-genres-retry'));
    await pumpUntil(tester, () => retry.evaluate().isNotEmpty, step: const Duration(milliseconds: 100));
    await tester.tap(retry);
    await pumpUntil(tester, () => find.text('Comicità').evaluate().isNotEmpty, step: const Duration(milliseconds: 100));
    debugPrint = print;
    expect(logged.where((m) => m.contains('podcast categories failed')), hasLength(1));
    await h.dispose(tester);
  });
}
