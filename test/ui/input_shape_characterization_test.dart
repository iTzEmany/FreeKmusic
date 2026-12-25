// F-1602/F-1603 (fase 254): text boxes are radius 12 with a border in every state; only the searches are pills.
import 'package:codecore/providers/issue_providers.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_editor.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_romanization_editor.dart';
import 'package:codecore/ui/screens/settings/report_issue_screen.dart';
import 'package:codecore/ui/screens/share/receive_tab.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/widgets/search_input_decoration.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

/// Corner radius of the outline border an InputDecorator draws; null = no outline border.
double? _radius(InputBorder? b) => b is OutlineInputBorder ? b.borderRadius.topLeft.x : null;

/// The border radius of every text field on screen: what the field sets itself, else the theme's.
List<double?> _fieldRadii(WidgetTester t) {
  final theme = Theme.of(t.element(find.byType(InputDecorator).first)).inputDecorationTheme;
  return [
    for (final d in t.widgetList<InputDecorator>(find.byType(InputDecorator)))
      _radius(d.decoration.border ?? theme.border),
  ];
}

void main() {
  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(600, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  test('the theme boxes every field at radius 12, in every state', () {
    final it = buildThemeFromColors(CcColors.notte, false).inputDecorationTheme;
    final all = [
      it.border,
      it.enabledBorder,
      it.focusedBorder,
      it.errorBorder,
      it.focusedErrorBorder,
      it.disabledBorder,
    ];
    expect(all.map(_radius), everyElement(CcDims.rCard));
    expect(all.map((b) => b!.borderSide.width), [1, 1, 2, 2, 2, 1]);
    expect(it.enabledBorder!.borderSide.color, CcColors.notte.textFaint);
    expect(it.focusedBorder!.borderSide.color, CcColors.notte.accent);
    expect(it.errorBorder!.borderSide.color, CcColors.notte.error);
  });

  testWidgets('a field without override takes the theme box', (t) async {
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: TextField()));
    expect(_fieldRadii(t), [CcDims.rCard]);
    await h.dispose(t);
  });

  testWidgets('a search field is a pill, at rest and focused', (t) async {
    final h = await Harness.create(t);
    late InputDecoration d;
    await h.pump(t, Scaffold(body: Builder(builder: (c) {
      d = searchInputDecoration(c, hint: 'x');
      return TextField(decoration: d);
    })));
    expect([d.border, d.enabledBorder, d.focusedBorder].map(_radius), everyElement(CcDims.rPill));
    expect(_fieldRadii(t), [CcDims.rPill]);
    await h.dispose(t);
  });

  testWidgets('the report-issue screen fields follow the theme', (t) async {
    phone(t);
    final h = await Harness.create(t);
    await h.pump(t, const ReportIssueScreen(), extraOverrides: [
      issueTechInfoProvider.overrideWith((ref) async => throw StateError('no tech info')),
    ]);
    expect(_fieldRadii(t), [CcDims.rCard, CcDims.rCard]);
    await h.dispose(t);
  });

  testWidgets('the receive tab address and PIN follow the theme', (t) async {
    phone(t);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: ReceiveTab()));
    expect(_fieldRadii(t), [CcDims.rCard, CcDims.rCard]);
    await h.dispose(t);
  });

  testWidgets('the lyrics editor and the romanization editor follow the theme', (t) async {
    phone(t);
    final h = await Harness.create(t, tracks: 1);
    final track = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!.single;
    await h.pump(t, LyricsEditorScreen(track: track));
    expect(_fieldRadii(t), [CcDims.rCard], reason: 'lyrics editor');
    await h.pump(t, RomanizationEditorScreen(trackId: track.id, initial: 'a'));
    expect(_fieldRadii(t), [CcDims.rCard], reason: 'romanization editor');
    await h.dispose(t);
  });

  testWidgets('a long error in a narrow field is read whole', (t) async {
    const error = 'Écrivez le temps sous la forme m:ss, par exemple 3:50';
    await t.pumpWidget(MaterialApp(
      theme: buildThemeFromColors(CcColors.notte, false),
      home: const Scaffold(
        body: SizedBox(width: 170, child: TextField(decoration: InputDecoration(labelText: 'Inizio', errorText: error))),
      ),
    ));
    await t.pumpAndSettle();
    final text = t.renderObject<RenderParagraph>(find.descendant(of: find.text(error), matching: find.byType(RichText)));
    expect(text.didExceedMaxLines, isFalse);
  });
}
