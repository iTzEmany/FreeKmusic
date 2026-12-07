import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_youtube.dart';
import '../support/search_input.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('typing shows library results and sends no online request until Enter or the «Cerca online» row', (tester) async {
    // F-712 (D-866, D-881): flipped in phase 187.
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sem = tester.ensureSemantics();
    final h = await Harness.create(tester, tracks: 4);
    final svc = FakeYoutube();
    await h.pump(tester, const SearchScreen(), extraOverrides: [youtubeServiceProvider.overrideWithValue(svc)]);
    typeSearch(tester, 'Song 1');
    await tester.pump(const Duration(milliseconds: 600));
    await indexReady(tester);
    await _settle(tester);
    expect(find.byType(TrackRow), findsWidgets);
    expect(find.text('Cerca online: Song 1'), findsOneWidget);
    expect(svc.calls, isEmpty, reason: 'zero network calls while typing');
    expect(find.bySemanticsLabel('Cerca o incolla un link'), findsWidgets, reason: 'TalkBack name with text typed (F-705)');
    await tester.tap(find.byKey(const ValueKey('search-online-row')));
    await _settle(tester);
    expect(svc.calls, isNotEmpty, reason: 'the row sends the online search');
    sem.dispose();
    await h.dispose(tester);
  });
}
