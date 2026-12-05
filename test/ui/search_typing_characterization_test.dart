import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:flutter/material.dart';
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
  testWidgets('typing shows no library result and sends no online request until Enter', (tester) async {
    // CHAR-DEFECT F-712: flips on purpose in phase 187
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    final svc = FakeYoutube();
    await h.pump(tester, const SearchScreen(), extraOverrides: [youtubeServiceProvider.overrideWithValue(svc)]);
    typeSearch(tester, 'Song 1');
    await tester.pump(const Duration(milliseconds: 600));
    await _settle(tester);
    expect(find.byType(TrackRow), findsNothing);
    expect(svc.calls, isEmpty);
    await h.dispose(tester);
  });
}
