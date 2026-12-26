import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/user_activity_provider.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/widgets/cc_search_field.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

var _activity = UserActivity();

Future<(TextEditingController, FocusNode)> _pump(
  WidgetTester t, {
  VoidCallback? onClear,
  ValueChanged<String>? onQuery,
  ValueChanged<String>? onChanged,
  Duration debounce = CcTiming.debounce,
}) async {
  _activity = UserActivity();
  final c = TextEditingController();
  final f = FocusNode();
  addTearDown(c.dispose);
  addTearDown(f.dispose);
  await t.pumpWidget(
    ProviderScope(
      overrides: [userActivityProvider.overrideWithValue(_activity)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('it'),
        home: Scaffold(
          body: CcSearchField(
            controller: c,
            focusNode: f,
            hint: 'Cerca',
            onClear: onClear,
            onQuery: onQuery,
            debounce: debounce,
            onChanged: onChanged,
          ),
        ),
      ),
    ),
  );
  return (c, f);
}

Future<void> _pumpAgain(WidgetTester t, TextEditingController c, List<String> queries) => t.pumpWidget(
  ProviderScope(
    overrides: [userActivityProvider.overrideWithValue(_activity)],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('it'),
      home: Scaffold(body: CcSearchField(controller: c, hint: 'Cerca', onQuery: queries.add)),
    ),
  ),
);

void main() {
  testWidgets('the page search bar: named hint, 16 px sides, ✕ and Esc clear', (t) async {
    final c = TextEditingController();
    addTearDown(c.dispose);
    final queries = <String>[];
    await t.pumpWidget(
      ProviderScope(
        overrides: [userActivityProvider.overrideWithValue(UserActivity())],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('it'),
          home: Scaffold(
            body: Column(children: [PageSearchBar(controller: c, name: 'Preferiti', onQuery: queries.add)]),
          ),
        ),
      ),
    );
    expect(find.text('Cerca in Preferiti'), findsOneWidget);
    final box = t.getRect(find.byType(TextField));
    expect((box.left, box.right), (16.0, 800 - 16.0));
    expect(box.height, greaterThanOrEqualTo(48));
    await t.enterText(find.byType(TextField), 'abc');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.tap(find.byType(TextField)); // Enter leaves the field
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(c.text, isEmpty);
    expect(queries, ['abc', '']);
    await t.sendKeyEvent(LogicalKeyboardKey.escape); // empty: leaves the field
    await t.pump();
    expect(t.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isFalse);
  });

  testWidgets('the search box is a pill with the lens', (t) async {
    await _pump(t);
    final d = t.widget<TextField>(find.byType(TextField)).decoration!;
    expect((d.enabledBorder! as OutlineInputBorder).borderRadius.topLeft.x, CcDims.rPill);
    expect(find.byIcon(Icons.search_rounded), findsOneWidget);
  });

  testWidgets('with text the ✕ clears it', (t) async {
    final (c, f) = await _pump(t);
    f.requestFocus();
    await t.enterText(find.byType(TextField), 'abc');
    await t.pump();
    await t.tap(find.byTooltip('Cancella ricerca'));
    await t.pump();
    expect(c.text, isEmpty);
    expect(f.hasFocus, isTrue);
  });

  testWidgets('the ✕ calls onClear, and a mouse click keeps the focus', (
    t,
  ) async {
    var cleared = 0;
    final (c, f) = await _pump(t, onClear: () => cleared++);
    f.requestFocus();
    await t.enterText(find.byType(TextField), 'abc');
    await t.pump();
    await t.tap(
      find.byTooltip('Cancella ricerca'),
      kind: PointerDeviceKind.mouse,
    );
    await t.pump();
    expect(cleared, 1);
    expect(f.hasFocus, isTrue);
    expect(c.text, 'abc'); // onClear replaces the default clear
  });

  testWidgets('empty and focused the ✕ hides the keyboard', (t) async {
    final (_, f) = await _pump(t);
    expect(find.byTooltip('Chiudi tastiera'), findsNothing);
    f.requestFocus();
    await t.pump();
    await t.tap(find.byTooltip('Chiudi tastiera'));
    await t.pump();
    expect(f.hasFocus, isFalse);
    expect(find.byTooltip('Cancella ricerca'), findsNothing);
  });

  testWidgets('empty and unfocused there is no ✕; typing shows it', (t) async {
    final (c, _) = await _pump(t);
    expect(find.byTooltip('Cancella ricerca'), findsNothing);
    c.text = 'a';
    await t.pump();
    expect(find.byTooltip('Cancella ricerca'), findsOneWidget);
  });

  testWidgets('without a focusNode it owns one; onChanged and autofocus work', (
    t,
  ) async {
    final c = TextEditingController();
    addTearDown(c.dispose);
    String? changed;
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('it'),
          home: Scaffold(
            body: CcSearchField(
              controller: c,
              hint: 'Cerca',
              autofocus: true,
              onChanged: (v) => changed = v,
            ),
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.byTooltip('Chiudi tastiera'), findsOneWidget); // focused
    await t.enterText(find.byType(TextField), 'abc');
    expect(changed, 'abc');
  });

  testWidgets('the default ✕ also reports an empty onChanged', (t) async {
    final c = TextEditingController(text: 'abc');
    addTearDown(c.dispose);
    String? changed;
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('it'),
        home: Scaffold(
          body: CcSearchField(
            controller: c,
            hint: 'Cerca',
            onChanged: (v) => changed = v,
          ),
        ),
      ),
    );
    await t.tap(find.byTooltip('Cancella ricerca'));
    await t.pump();
    expect(c.text, isEmpty);
    expect(changed, '');
  });

  testWidgets('a longer debounce is honoured; emptying the field is at once', (
    t,
  ) async {
    final got = <String>[];
    await _pump(t, onQuery: got.add, debounce: CcTiming.radioDebounce);
    await t.enterText(find.byType(TextField), 'abc');
    await t.pump(CcTiming.debounce);
    expect(got, isEmpty);
    await t.pump(CcTiming.radioDebounce - CcTiming.debounce);
    expect(got, ['abc']);
    await t.enterText(find.byType(TextField), '');
    expect(got, ['abc', '']);
  });

  testWidgets('onQuery waits for the debounce, trims and skips repeats', (
    t,
  ) async {
    final got = <String>[];
    await _pump(t, onQuery: got.add);
    await t.enterText(find.byType(TextField), 'ab');
    await t.enterText(find.byType(TextField), ' abc ');
    await t.pump(CcTiming.debounce - const Duration(milliseconds: 1));
    expect(got, isEmpty);
    await t.pump(const Duration(milliseconds: 1));
    expect(got, ['abc']);
    await t.enterText(find.byType(TextField), 'abc  ');
    await t.pump(CcTiming.debounce);
    expect(got, ['abc']);
  });

  testWidgets(
    'onQuery runs at once on Enter and on the ✕, and typing touches the activity',
    (t) async {
      final got = <String>[];
      await _pump(t, onQuery: got.add);
      expect(_activity.lastActivityAt, isNull);
      await t.enterText(find.byType(TextField), 'abc');
      expect(_activity.lastActivityAt, isNotNull);
      await t.testTextInput.receiveAction(TextInputAction.search);
      expect(got, ['abc']);
      await t.pump();
    await t.tap(find.byIcon(Icons.close_rounded));
      await t.pump();
      expect(got, ['abc', '']);
      await t.pump(CcTiming.debounce);
      expect(got, ['abc', '']);
    },
  );

  testWidgets('typing touches the activity even without onQuery', (t) async {
    await _pump(t);
    await t.enterText(find.byType(TextField), 'abc');
    expect(_activity.lastActivityAt, isNotNull);
  });

  testWidgets('Enter does not report onChanged again', (t) async {
    final changed = <String>[];
    await _pump(t, onQuery: (_) {}, onChanged: changed.add);
    await t.enterText(find.byType(TextField), 'abc');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pump();
    expect(changed, ['abc']);
  });

  testWidgets('unmounting mid-debounce never calls onQuery', (t) async {
    final got = <String>[];
    await _pump(t, onQuery: got.add);
    await t.enterText(find.byType(TextField), 'abc');
    await t.pumpWidget(const SizedBox());
    await t.pump(CcTiming.debounce * 2);
    expect(got, isEmpty);
  });

  testWidgets('going back to the last queried text does not repeat onQuery', (
    t,
  ) async {
    final got = <String>[];
    await _pump(t, onQuery: got.add);
    await t.enterText(find.byType(TextField), 'ab');
    await t.pump(CcTiming.debounce);
    // Inside the debounce: ab -> abc -> ab.
    await t.enterText(find.byType(TextField), 'abc');
    await t.enterText(find.byType(TextField), 'ab');
    await t.pump(CcTiming.debounce);
    expect(got, ['ab']);
    // Outside the debounce: abc fires, then ab fires once more, never twice in a row.
    await t.enterText(find.byType(TextField), 'abc');
    await t.pump(CcTiming.debounce);
    await t.enterText(find.byType(TextField), 'ab');
    await t.pump(CcTiming.debounce);
    expect(got, ['ab', 'abc', 'ab']);
  });

  testWidgets('text cleared by the owner drops the query still waiting', (t) async {
    final queries = <String>[];
    final (c, _) = await _pump(t, onQuery: queries.add);
    await t.enterText(find.byType(TextField), 'zz');
    await t.pump(const Duration(milliseconds: 20));
    c.clear();
    // The owner rebuilds, as after «Cancella ricerca».
    await _pumpAgain(t, c, queries);
    await t.pump(const Duration(seconds: 1));
    expect(queries, isEmpty);
  });
}
