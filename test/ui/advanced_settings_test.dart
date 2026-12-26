import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/settings_groups.dart';

void main() {
  testWidgets('advanced settings move the cut-offs and keep the gap; reset works',
      (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(tester, const Scaffold(body: AdvancedSettingsTiles()));

    expect(find.text('Importazione: quando fidarsi senza chiedere, 80%'), findsOneWidget);
    expect(find.text('Importazione: quando chiedere conferma, 55%'), findsOneWidget);

    // Dragging the «review» slider far right is held back by the «sure» one.
    await tester.drag(find.byType(Slider).last, const Offset(600, 0));
    await tester.pump(const Duration(milliseconds: 500));
    var s = h.store.readSettings();
    expect(s.importThresholds.review, lessThanOrEqualTo(s.importThresholds.sure - 0.049));

    await tester.tap(find.text('Valori predefiniti dell’importazione'));
    await tester.pump(const Duration(milliseconds: 500));
    s = h.store.readSettings();
    expect(s.importThresholds.sure, 0.80);
    expect(s.importThresholds.review, 0.55);
    await h.dispose(tester);
  });
}
