import 'package:codecore/ui/screens/home/home_screen.dart';
import 'package:codecore/ui/screens/library/library_big_shortcuts.dart';
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/widgets/tab_header.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_shots/support/shot_harness.dart' show loadFonts;
import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  // fixed wait: the pages' first database reads, nothing on screen tells them apart
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final size in const [Size(360, 800), Size(1440, 900)]) {
    testWidgets('the title stays put from tab to tab at ${size.width.round()} px', (tester) async {
      await loadFonts(); // the test font would wrap the greeting
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 4);
      final spots = <String, Offset>{};
      for (final MapEntry(key: name, value: page) in <String, Widget>{
        'home': const HomeScreen(),
        'search': const SearchScreen(),
        'library': const LibraryScreen(),
      }.entries) {
        await h.pump(tester, page);
        await _settle(tester);
        final title = find.descendant(of: find.byType(TabHeader), matching: find.byType(Text)).first;
        expect(tester.widget<Text>(title).style!.fontSize, CcDims.pageTitle, reason: name);
        spots[name] = tester.getRect(title).centerLeft;
        await tester.pump(const Duration(seconds: 10));
      }
      expect(spots.values.toSet(), hasLength(1), reason: '$spots');
      // The Library's buttons start on the same edge as its title.
      final buttons = find.byType(LibraryBigShortcuts);
      expect(tester.getTopLeft(buttons).dx + CcDims.margin, spots['library']!.dx, reason: 'buttons');
      await h.dispose(tester);
    });
  }

  testWidgets('a header, with its actions on the right, at 200 % on 360 px', (tester) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: Column(
              children: [
                TabHeader('Buon pomeriggio', actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.add))]),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSemantics(find.text('Buon pomeriggio')), matchesSemantics(label: 'Buon pomeriggio', isHeader: true));
    expect(tester.getRect(find.byType(IconButton)).right, 360 - CcDims.gap4);
    semantics.dispose();
  });
}
