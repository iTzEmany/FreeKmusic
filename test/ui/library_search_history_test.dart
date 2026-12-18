import 'package:codecore/providers/settings_providers.dart' show settingsProvider;
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester t) async {
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('Library search history: saved on Enter only, listed, removable, deduped, capped', (t) async {
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 2);
    await h.pump(t, const LibraryScreen());
    await _settle(t);
    final c = ProviderScope.containerOf(t.element(find.byType(LibraryScreen)));
    List<String> saved() => c.read(settingsProvider).recentLibrarySearches;

    await t.tap(find.byIcon(Icons.search_rounded));
    await _settle(t);
    expect(find.text('Ricerche recenti'), findsNothing, reason: 'no history, no header');

    await t.enterText(find.byType(TextField), 'ab');
    await t.pump(const Duration(milliseconds: 400));
    expect(saved(), isEmpty, reason: 'typing alone saves nothing');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect(saved(), ['ab']);

    c.read(settingsProvider.notifier).update(
      (s) => s.copyWith(recentLibrarySearches: [for (var i = 0; i < 10; i++) 'q$i']),
    );
    await t.enterText(find.byType(TextField), 'Q3');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect(saved().length, 10);
    expect(saved().first, 'Q3');
    expect(saved().where((e) => e.toLowerCase() == 'q3'), hasLength(1));

    await t.enterText(find.byType(TextField), '');
    await t.pump(const Duration(milliseconds: 400));
    await _settle(t);
    expect(find.text('Ricerche recenti'), findsOneWidget);
    await t.tap(find.byIcon(Icons.close_rounded).first);
    await t.pump();
    expect(saved().first, 'q0');
    expect(saved().length, 9);

    await t.tap(find.text('q0'));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, 'q0');
    await h.dispose(t);
  });
}
