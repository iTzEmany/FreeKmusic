import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/ui/widgets/sort_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// A page whose button opens the sheet; [calls] collects what it reports.
  Future<(Harness, List<SortSpec>)> open(WidgetTester tester, ListScreen? screen, SortSpec selected) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    final calls = <SortSpec>[];
    await h.pump(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showSortSheet(context: context, screen: screen, selected: selected, onChanged: calls.add),
            child: const Text('apri'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('apri'));
    await settle(tester);
    return (h, calls);
  }

  bool ignoring(WidgetTester tester) =>
      tester.widget<IgnorePointer>(find.byKey(const ValueKey('sort-direction'))).ignoring;

  testWidgets('the criteria of the screen, in order; the direction in words flips and stays open', (tester) async {
    final (h, calls) = await open(tester, ListScreen.artists, const SortSpec(SortKey.plays, false));
    final rows = [for (final t in tester.widgetList<ListTile>(find.byType(ListTile))) (t.title! as Text).data];
    expect(rows.skip(1), [
      'Nome',
      'Data di aggiunta',
      'Ultimo ascolto',
      'Più ascoltati',
      'Durata',
      'Numero di album',
      'Numero di brani',
    ]);
    expect(ignoring(tester), isFalse);
    await tester.tap(find.text('Dal più basso'));
    await settle(tester);
    expect(calls, [const SortSpec(SortKey.plays, true)]);
    expect(find.text('Durata'), findsOneWidget, reason: 'still open');
    await tester.tap(find.text('Nome'));
    await settle(tester);
    expect(calls.last, SortSpec.title);
    expect(find.text('Durata'), findsNothing, reason: 'closed');
    await h.dispose(tester);
  });

  testWidgets('the chosen criterion again flips its direction and closes', (tester) async {
    final (h, calls) = await open(tester, ListScreen.albums, SortSpec.title);
    expect(find.text('A-Z'), findsOneWidget);
    await tester.tap(find.text('Titolo'));
    await settle(tester);
    expect(calls, [const SortSpec(SortKey.title, false)]);
    expect(find.text('Titolo'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('an open playlist: no direction in personal order, year starts from the latest', (tester) async {
    final (h, calls) = await open(tester, null, SortSpec.personal);
    expect(ignoring(tester), isTrue);
    await tester.tap(find.text('Decrescente'), warnIfMissed: false);
    await tester.tap(find.text('Ordine personale'));
    await settle(tester);
    expect(calls, isEmpty);
    await tester.tap(find.text('apri'));
    await settle(tester);
    await tester.tap(find.text('Anno'));
    await settle(tester);
    expect(calls, [SortSpec.year]);
    await h.dispose(tester);
  });

  testWidgets('at 200 % on 360 dp, in French, no label of the sheet is cut', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await Harness.create(tester);
    // One criterion per pair of direction labels.
    for (final key in [SortKey.title, SortKey.added, SortKey.duration]) {
      await h.pump(
        tester,
        Scaffold(
          key: ValueKey(key),
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSortSheet(
                context: context,
                screen: ListScreen.albums,
                selected: SortSpec(key, true),
                onChanged: (_) {},
              ),
              child: const Text('apri'),
            ),
          ),
        ),
        locale: const Locale('fr'),
      );
      await tester.tap(find.text('apri'));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: '$key');
      final texts = find.descendant(of: find.byType(BottomSheet), matching: find.byType(RichText));
      for (final p in tester.renderObjectList<RenderParagraph>(texts)) {
        expect(p.didExceedMaxLines, isFalse, reason: '$key: ${p.text.toPlainText()}');
      }
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);
    }
    await h.dispose(tester);
  });
}
