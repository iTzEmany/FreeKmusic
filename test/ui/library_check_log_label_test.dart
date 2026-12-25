// F-1865: the button of «Controllo libreria» opens Secondo parere and says so, not «Registro».
import 'package:codecore/l10n/l10n_for.dart';
import 'package:codecore/providers/second_opinion_providers.dart';
import 'package:codecore/services/online/enrich/second_opinion.dart' show SecondOpinionKind;
import 'package:codecore/ui/screens/library/library_check_screen.dart';
import 'package:codecore/ui/screens/library/second_opinion_log_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

/// One track already checked: the button shows.
class _Checked extends SecondOpinionNotifier {
  @override
  SecondOpinionState build() => SecondOpinionState(log: [
    SecondOpinionLine(trackId: 1, title: 'Song', artist: null, at: DateTime(2026), kind: SecondOpinionKind.values.first),
  ]);

  @override
  Future<void> run(List<int> ids, {bool force = false}) async {}
}

void main() {
  testWidgets('«Secondo parere» opens the second opinion log', (t) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 2);
    await h.pump(t, const LibraryCheckScreen(), extraOverrides: [secondOpinionJobProvider.overrideWith(_Checked.new)]);
    final button = find.byKey(const ValueKey('check-log'));
    await pumpUntil(t, () => button.evaluate().isNotEmpty, reason: 'the button');
    expect(find.descendant(of: button, matching: find.text(l10nFor('it').secondOpinionLogTitle)), findsOneWidget);
    expect(find.text('Registro'), findsNothing);
    await t.tap(button);
    await t.pumpAndSettle();
    expect(find.byType(SecondOpinionLogScreen), findsOneWidget);
    await h.dispose(t);
  });
}
