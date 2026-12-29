import 'package:codecore/ui/screens/cleanup/hidden_tracks_screen.dart';
import 'package:codecore/ui/widgets/empty_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  late Harness h;

  Future<void> open(WidgetTester tester, {required int hidden, double textScale = 1, double width = 400, String locale = 'it', List<String> seed = const []}) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 3);
    await tester.runAsync(() => h.db.customUpdate(
        'UPDATE tracks SET ignored = 1 WHERE title IN (${[for (var i = 0; i < hidden; i++) "'Song $i'"].join(',')})'));
    for (final q in seed) {
      await tester.runAsync(() => h.db.customUpdate(q));
    }
    await h.pump(tester, const HiddenTracksScreen(), textScale: textScale, locale: Locale(locale));
    await _settle(tester);
  }

  Future<int> hiddenCount(WidgetTester tester) async =>
      (await tester.runAsync(() => h.db.customSelect('SELECT COUNT(*) AS n FROM tracks WHERE ignored = 1').getSingle()))!
          .data['n']! as int;

  testWidgets('the hidden tracks are listed under the count, the visible one is not', (tester) async {
    await open(tester, hidden: 2);
    expect(find.text('Brani nascosti'), findsOneWidget);
    expect(find.text('Song 0'), findsOneWidget);
    expect(find.text('Song 1'), findsOneWidget);
    expect(find.text('Song 2'), findsNothing);
    expect(find.text('2 brani nascosti dalla libreria'), findsOneWidget);
    expect(find.byIcon(Icons.more_vert_rounded), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('«Ripristina» on the row brings one back and «Annulla» hides it again', (tester) async {
    await open(tester, hidden: 2);
    expect(find.bySemanticsLabel('Ripristina Song 0'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Ripristina').first);
    await _settle(tester);
    expect(await hiddenCount(tester), 1);
    expect(find.text('«Song 0» è di nuovo in libreria'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    expect(await hiddenCount(tester), 2);
    expect(find.text('Song 0'), findsOneWidget);
    await h.dispose(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('two copies with the same title and artist say what tells them apart, text $scale', (tester) async {
      await open(tester, hidden: 0, textScale: scale, width: 360, seed: [
        for (final (id, path) in [(1, '/music/a/copy.mp3'), (2, '/music/b/copy.mp3'), (3, '/music/c/other.mp3')])
          "UPDATE tracks SET ignored = 1, title = '${id == 3 ? 'Alone' : 'Twin'}', artist = 'Ada', path = '$path' WHERE id = $id",
      ]);
      for (final folder in ['/music/a', '/music/b']) {
        await tester.scrollUntilVisible(find.text(folder), 200);
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsLabel(RegExp('^Ripristina Twin, copy.mp3, $folder')), findsOneWidget);
      }
      expect(find.text('copy.mp3'), findsWidgets);
      expect(find.text('other.mp3'), findsNothing, reason: 'a row that looks like no other says nothing more');
      await h.dispose(tester);
    });
  }

  testWidgets('at 200 % text on 360 dp the row and its button fit', (tester) async {
    await open(tester, hidden: 1, textScale: 2, width: 360);
    final button = find.widgetWithText(OutlinedButton, 'Ripristina');
    await tester.ensureVisible(button);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    expect(tester.getTopLeft(button).dy, greaterThanOrEqualTo(tester.getBottomLeft(find.text('Song 0')).dy));
    await h.dispose(tester);
  });

  testWidgets('long press picks, select all and «Ripristina» restore several at once; then the empty message', (tester) async {
    await open(tester, hidden: 3);
    await tester.longPress(find.text('Song 0'));
    await _settle(tester);
    expect(find.text('1 selezionato'), findsOneWidget);
    await tester.tap(find.byTooltip('Seleziona tutto'));
    await _settle(tester);
    expect(find.text('3 selezionati'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('restore-selected')));
    await _settle(tester);
    expect(await hiddenCount(tester), 0);
    expect(find.text('3 brani ripristinati'), findsOneWidget);
    expect(find.text('Nessun brano nascosto'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('empty: one sentence, what hiding is, and the way to the duplicates', (tester) async {
    await open(tester, hidden: 0);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('Nessun brano nascosto'), findsOneWidget);
    expect(find.textContaining('I doppioni uniti non compaiono in libreria'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Duplicati'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('on a big screen the list stays 960 wide', (tester) async {
    await open(tester, hidden: 1); // sets a phone size and resets it at the end
    tester.view.physicalSize = const Size(1920, 1000);
    await _settle(tester);
    expect(tester.getSize(find.byType(ListView)).width, 960);
    expect(tester.getTopLeft(find.text('1 brano nascosto dalla libreria')).dx,
        tester.getTopLeft(find.byType(ListView)).dx + 16, reason: 'the sentence starts where the rows do');
    await h.dispose(tester);
  });

  for (final width in [320.0, 360.0]) {
    for (final scale in [1.0, 1.15, 1.3, 1.45]) {
      testWidgets('German at $width dp, text $scale: the title keeps a usable width', (tester) async {
        await open(tester, hidden: 1, textScale: scale, width: width, locale: 'de');
        expect(tester.takeException(), isNull);
        final title = tester.renderObject<RenderBox>(find.text('Song 0')).constraints.maxWidth;
        expect(title, greaterThanOrEqualTo(120 * scale));
        await h.dispose(tester);
      });
    }
  }

  testWidgets('restore, «Annulla», restore again', (tester) async {
    await open(tester, hidden: 1);
    for (final undo in [true, false]) {
      await tester.tap(find.widgetWithText(OutlinedButton, 'Ripristina'));
      await _settle(tester);
      expect(await hiddenCount(tester), 0);
      if (undo) {
        await tester.tap(find.text('Annulla'));
        await _settle(tester);
        expect(await hiddenCount(tester), 1);
      }
    }
    await h.dispose(tester);
  });

  testWidgets('on a desktop the focus goes to «Ripristina», never to a row that does nothing', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await open(tester, hidden: 1);
    final row = find.ancestor(of: find.text('Song 0'), matching: find.byType(InkWell));
    expect(tester.widget<InkWell>(row).canRequestFocus, isFalse);
    expect(tester.widget<InkWell>(row).excludeFromSemantics, isTrue);
    await tester.tap(find.text('Song 0'));
    await _settle(tester);
    expect(await hiddenCount(tester), 1);
    debugDefaultTargetPlatformOverride = null;
    await h.dispose(tester);
  });
}
