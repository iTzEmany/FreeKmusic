import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/ui/widgets/trim_handles.dart' show TrimHandle;
import 'package:codecore/ui/widgets/trim_sheet.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  // fixed wait: the in-memory DB answers in real time
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

/// Track 0 lasts 3:05 (185000 ms). The sheet opens on the row as the test sets it.
Future<Harness> _open(WidgetTester tester, {int? start, int? end, Size size = const Size(700, 1200)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: 1);
  await h.db.update(h.db.tracks).write(TracksCompanion(trimStartMs: Value(start), trimEndMs: Value(end)));
  final t0 = (await tester.runAsync(() => h.db.select(h.db.tracks).getSingle()))!;
  await h.pump(
    tester,
    Builder(builder: (c) => TextButton(onPressed: () => showTrimSheet(c, t0), child: const Text('open'))),
  );
  await tester.tap(find.text('open'));
  await _settle(tester);
  return h;
}

Future<Track> _row(WidgetTester tester, Harness h) async => (await tester.runAsync(() => h.db.select(h.db.tracks).getSingle()))!;

Finder _handle(String label) => find.bySemanticsLabel(label);

void main() {
  testWidgets('keeps the bottom row above the system navigation bar', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 83);
    tester.view.viewPadding = const FakeViewPadding(bottom: 83);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await _open(tester);
    expect(tester.getBottomLeft(find.text('Salva')).dy, lessThanOrEqualTo(1200 - 83));
  });

  testWidgets('keys 1 s and Shift 10 s move the start; save stores 0:35', (tester) async {
    final h = await _open(tester);
    await tester.tap(find.byType(TrimHandle).first);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(); // a frame between keys, as a person types
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    for (var i = 0; i < 5; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(); // a frame between keys, as a person types
    }
    await tester.pump();
    expect(find.text('0:35'), findsWidgets);
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    final t = await _row(tester, h);
    expect((t.trimStartMs, t.trimEndMs), (35000, null));
    await h.dispose(tester);
  });

  testWidgets('dragging the end handle moves it by whole seconds and never past the start', (tester) async {
    final h = await _open(tester, start: 60000);
    final box = tester.getRect(find.byType(TrimHandle).last);
    await tester.dragFrom(box.center, const Offset(-120, 0));
    await tester.pump();
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    final row = await _row(tester, h);
    expect(row.trimEndMs! % 1000, 0);
    expect(row.trimEndMs!, lessThan(185000));
    expect(row.trimEndMs!, greaterThanOrEqualTo(60000));
    await h.dispose(tester);
  });

  testWidgets('screen reader: increase and decrease move a handle by 1 s and the value reads as a time', (tester) async {
    final sem = tester.ensureSemantics();
    final h = await _open(tester, start: 35000);
    tester.semantics.performAction(find.semantics.byLabel('Inizio'), SemanticsAction.increase);
    await tester.pump();
    final node = tester.getSemantics(_handle('Inizio'));
    expect(node.value, '0:36');
    expect(node.increasedValue, '0:37');
    expect(node.decreasedValue, '0:35');
    tester.semantics.performAction(find.semantics.byLabel('Fine'), SemanticsAction.decrease);
    await tester.pump();
    expect(tester.getSemantics(_handle('Fine')).value, '3:04');
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    final t = await _row(tester, h);
    expect((t.trimStartMs, t.trimEndMs), (36000, 184000));
    sem.dispose();
    await h.dispose(tester);
  });

  testWidgets('the ± buttons step 1 s', (tester) async {
    final h = await _open(tester, start: 35000);
    await tester.tap(find.byTooltip('Inizio: 1 secondo avanti'));
    await tester.pump();
    await tester.tap(find.byTooltip('Inizio: 1 secondo avanti'));
    await tester.pump();
    await tester.tap(find.byTooltip('Fine: 1 secondo indietro'));
    await tester.pump();
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    final t = await _row(tester, h);
    expect((t.trimStartMs, t.trimEndMs), (37000, 184000));
    await h.dispose(tester);
  });

  testWidgets('under 5 s: red message, «Salva» off, nothing saved', (tester) async {
    final h = await _open(tester, start: 100000, end: 104000);
    expect(find.text('Restano meno di 5 secondi'), findsOneWidget);
    final save = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Salva'));
    expect(save.onPressed, isNull);
    // One more second on the end makes 5 s: accepted.
    await tester.tap(find.byTooltip('Fine: 1 secondo avanti'));
    await tester.pump();
    expect(find.text('Restano meno di 5 secondi'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('«Annulla» leaves the row as it was', (tester) async {
    final h = await _open(tester, start: 35000, end: 170000);
    await tester.tap(find.byTooltip('Inizio: 1 secondo avanti'));
    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    expect(find.text('Taglia inizio/fine'), findsNothing);
    final t = await _row(tester, h);
    expect((t.trimStartMs, t.trimEndMs), (35000, 170000));
    await h.dispose(tester);
  });

  testWidgets('«Ripristina intero» then save removes both points', (tester) async {
    final h = await _open(tester, start: 35000, end: 170000);
    await tester.tap(find.text('Ripristina intero'));
    await tester.pump();
    expect(find.text('3:05'), findsWidgets);
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    final t = await _row(tester, h);
    expect((t.trimStartMs, t.trimEndMs), (null, null));
    expect(t.trimUpdatedAt, isNotNull);
    await h.dispose(tester);
  });

  testWidgets('handles and buttons are at least 48 dp and labelled', (tester) async {
    final sem = tester.ensureSemantics();
    final h = await _open(tester, start: 35000, end: 170000, size: const Size(360, 900));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    final r = tester.getRect(_handle('Inizio'));
    expect(r.width, greaterThanOrEqualTo(48));
    expect(r.height, greaterThanOrEqualTo(48));
    sem.dispose();
    await h.dispose(tester);
  });

  testWidgets('on a wide desktop window the sheet is a centred dialog of at most 560 px', (tester) async {
    debugIsDesktopOverride = true;
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await _open(tester, start: 35000, size: const Size(1440, 900));
    final w = tester.getSize(find.byType(TrimSheet)).width;
    expect(w, lessThanOrEqualTo(560));
    await h.dispose(tester);
  });


  testWidgets('a refused save shows the error and keeps the sheet open', (tester) async {
    final h = await _open(tester);
    await tester.runAsync(() => h.db.delete(h.db.tracks).go());
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    expect(find.text('Il brano è cambiato o non esiste più: non salvato'), findsOneWidget);
    expect(find.byType(TrimSheet), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('handles on top of each other: the left half grabs the start, the right half the end', (tester) async {
    final h = await _open(tester, start: 60000, end: 60000);
    final box = tester.getRect(find.byType(TrimHandle).first);
    await tester.dragFrom(box.center + const Offset(-10, 0), const Offset(-30, 0));
    await tester.pump();
    expect(tester.widget<TrimHandle>(find.byType(TrimHandle).first).valueMs, lessThan(60000));
    expect(tester.widget<TrimHandle>(find.byType(TrimHandle).last).valueMs, 60000);
    await h.dispose(tester);
  });
}
