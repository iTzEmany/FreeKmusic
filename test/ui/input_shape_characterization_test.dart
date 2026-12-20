// Flipped by F-1602 (fase 254): text boxes get one shape (radius 12); today the theme is a pill and six fields override it.
import 'package:codecore/providers/issue_providers.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_editor.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_romanization_editor.dart';
import 'package:codecore/ui/screens/settings/report_issue_screen.dart';
import 'package:codecore/ui/screens/share/receive_tab.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/theme/tokens.dart';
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

  test('the theme draws every field as a pill (radius 999), also when focused', () {
    final it = buildThemeFromColors(CcColors.notte, false).inputDecorationTheme;
    expect([_radius(it.border), _radius(it.enabledBorder), _radius(it.focusedBorder)], [999, 999, 999]);
    expect(it.border!.borderSide, BorderSide.none);
  });

  testWidgets('a field without override takes the theme pill', (t) async {
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: TextField()));
    expect(_fieldRadii(t), [999], reason: 'no own border: the theme one applies');
    await h.dispose(t);
  });

  testWidgets('override 1-2: the report-issue screen title and description use OutlineInputBorder() (radius 4)', (t) async {
    phone(t);
    final h = await Harness.create(t);
    await h.pump(t, const ReportIssueScreen(), extraOverrides: [
      issueTechInfoProvider.overrideWith((ref) async => throw StateError('no tech info')),
    ]);
    final r = _fieldRadii(t);
    expect(r.where((x) => x == 4), hasLength(2), reason: '$r');
    await h.dispose(t);
  });

  testWidgets('override 3-4: the receive tab address and PIN use OutlineInputBorder() (radius 4)', (t) async {
    phone(t);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: ReceiveTab()));
    final r = _fieldRadii(t);
    expect(r.where((x) => x == 4), hasLength(2), reason: '$r');
    await h.dispose(t);
  });

  testWidgets('override 5-6: the lyrics editor and the romanization editor use CcDims.rCard (12)', (t) async {
    phone(t);
    final h = await Harness.create(t, tracks: 1);
    final track = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!.single;
    await h.pump(t, LyricsEditorScreen(track: track));
    final lyrics = t.widget<InputDecorator>(find.byType(InputDecorator).first).decoration;
    expect(_radius(lyrics.border), CcDims.rCard, reason: 'lyrics editor');
    await h.pump(t, RomanizationEditorScreen(trackId: track.id, initial: 'a'));
    final roman = t.widget<InputDecorator>(find.byType(InputDecorator).first).decoration;
    expect(_radius(roman.border), CcDims.rCard, reason: 'romanization editor');
    await h.dispose(t);
  });
}
