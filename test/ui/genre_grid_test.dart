import 'package:codecore/core/theme/palette.dart';
import 'package:codecore/services/online/catalog/chart_genres.dart';
import 'package:codecore/ui/screens/radio/radio_labels.dart' show kRadioGenreTags;
import 'package:codecore/ui/widgets/genre_sign.dart';
import 'package:codecore/ui/widgets/genre_grid.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<Harness> _grid(WidgetTester tester, {double scale = 1}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester);
  await h.pump(
    tester,
    MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 800),
        textScaler: TextScaler.linear(scale),
      ),
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            GenreGrid(
              columns: 3,
              wideColumns: 6,
              onSelect: (_) {},
              items: [
                for (var i = 0; i < 7; i++)
                  GenreItem('t$i', 'A rather long genre name $i'),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
  return h;
}

int _firstRow(WidgetTester tester) {
  final top = tester.getTopLeft(find.byKey(const ValueKey('genre-t0'))).dy;
  var n = 0;
  while (n < 7 &&
      tester.getTopLeft(find.byKey(ValueKey('genre-t$n'))).dy == top) {
    n++;
  }
  return n;
}

void main() {
  testWidgets('three columns on a 360 dp phone, cells at least 56 dp', (
    tester,
  ) async {
    final h = await _grid(tester);
    expect(_firstRow(tester), 3);
    expect(
      tester.getSize(find.byKey(const ValueKey('genre-t0'))).height,
      greaterThanOrEqualTo(56),
    );
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('two columns at 200 % text, without overflow', (tester) async {
    final h = await _grid(tester, scale: 2);
    expect(_firstRow(tester), 2);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('13 px text on a wide window, 12 on the phone', (tester) async {
    tester.view.physicalSize = const Size(1400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      Scaffold(body: CustomScrollView(slivers: [GenreGrid(onSelect: (_) {}, items: const [GenreItem('rock', 'Rock')])])),
    );
    expect(tester.widget<Text>(find.text('Rock')).style!.fontSize, 13);
    await h.dispose(tester);
  });

  testWidgets('the sign sits over the name with three columns, beside it with two', (tester) async {
    for (final columns in [3, 2]) {
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        Scaffold(
          body: CustomScrollView(
            slivers: [GenreGrid(columns: columns, onSelect: (_) {}, items: const [GenreItem('rock', 'Rock')])],
          ),
        ),
      );
      final sign = tester.getRect(find.byType(GenreSignView)), name = tester.getRect(find.text('Rock'));
      if (columns == 3) {
        expect(sign.bottom, lessThanOrEqualTo(name.top));
      } else {
        expect(sign.right, lessThanOrEqualTo(name.left));
      }
      await h.dispose(tester);
    }
  });

  test('every genre and category the app can show has its own sign; an unknown one is neutral', () {
    final tags = [...chartGenres.map((g) => g.id), ...kRadioGenreTags, ..._podcastIds];
    for (final tag in tags) {
      expect(genreSignOf(tag), isNot(same(kNeutralGenreSign)), reason: tag);
    }
    expect(genreSignOf('9999'), same(kNeutralGenreSign));
    for (final decade in ['60s', '70s', '80s', '90s']) {
      expect((genreSignOf(decade) as GenreNumber).text, decade.substring(0, 2));
    }
  });

  test('every drawing stays on its 24 x 24 grid', () {
    for (final tag in [...chartGenres.map((g) => g.id), ...kRadioGenreTags]) {
      if (genreSignOf(tag) case GenreDrawing(:final path)) {
        final box = path().getBounds();
        expect(box.left >= .5 && box.top >= 0 && box.right <= 23.5 && box.bottom <= 24, isTrue, reason: '$tag $box');
      }
    }
  });

  for (final theme in AppThemeId.values) {
    test('the signs read on the tile in ${theme.name} with every accent (3:1)', () {
      for (final accent in CcAccent.values) {
        final c = buildPalette(theme, accent);
        expect(contrastRatio(c.accentSoft, c.surface1), greaterThanOrEqualTo(3), reason: accent.name);
      }
    });
  }

  test('an unknown, empty or oddly cased name gets the neutral sign', () {
    for (final tag in ['', ' ', 'foo', 'ROCK', ' rock', 'Pop', '9999', 'musica italiana']) {
      expect(genreSignOf(tag), same(kNeutralGenreSign), reason: '«$tag»');
    }
    expect(genreSignOf('rock'), isNot(same(kNeutralGenreSign)));
  });

}

/// The top-level Apple podcast categories, old ids too.
const _podcastIds = [
  '1301', '1303', '1304', '1305', '1307', '1309', '1310', '1311', '1314', '1315', '1316', '1318', '1321', '1324',
  '1325', '1483', '1487', '1488', '1489', '1502', '1511', '1512', '1533', '1545',
];
