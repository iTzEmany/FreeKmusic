import 'package:codecore/ui/widgets/cc_app_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the title is the 24 px page title; compactTitle keeps the theme one', (tester) async {
    for (final (compact, size) in [(false, 24.0), (true, 31.0)]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            appBarTheme: const AppBarTheme(titleTextStyle: TextStyle(fontSize: 31)),
          ),
          home: Scaffold(
            appBar: CcAppBar(
              title: 'Titolo',
              compactTitle: compact,
              actions: const [Icon(Icons.add)],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.add), findsOneWidget);
      final style = tester.widget<DefaultTextStyle>(
        find.ancestor(of: find.text('Titolo'), matching: find.byType(DefaultTextStyle)).first,
      ).style;
      expect(style.fontSize, size);
    }
  });

  testWidgets('a short title keeps the 56 px bar at 200 %', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(appBar: CcAppBar(title: 'Jam'), body: SizedBox.expand(key: Key('body'))),
        ),
      ),
    );
    expect(tester.getTopLeft(find.byKey(const Key('body'))).dy, kToolbarHeight);
  });

  testWidgets('a long title takes two lines at 200 %, the bar grows with it', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const title = 'Un titolo di pagina molto molto lungo';
    for (final (scale, height) in [(1.0, kToolbarHeight), (2.0, 74.0)]) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: const Size(360, 800), textScaler: TextScaler.linear(scale)),
            child: const Scaffold(appBar: CcAppBar(title: title), body: SizedBox.expand(key: Key('body'))),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getTopLeft(find.byKey(const Key('body'))).dy, height, reason: '$scale');
      final text = tester.widget<Text>(find.text(title));
      expect(text.maxLines, 2);
    }
  });

  testWidgets('preferredSize includes the bottom (TabBar)', (tester) async {
    const bottom = PreferredSize(preferredSize: Size.fromHeight(48), child: SizedBox());
    expect(const CcAppBar().preferredSize.height, kToolbarHeight);
    expect(const CcAppBar(title: 'x', compactTitle: true).preferredSize.height, kToolbarHeight);
    expect(const CcAppBar(bottom: bottom).preferredSize.height, kToolbarHeight + 48);
  });

  testWidgets('titleWidget wins over title', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(appBar: CcAppBar(title: 'a', titleWidget: Text('b'))),
      ),
    );
    expect(find.text('b'), findsOneWidget);
    expect(find.text('a'), findsNothing);
  });
}
