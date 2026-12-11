// 222.3 (F-704, F-1425): the tap targets the audit found under 48 dp, each on its own. The look stays
// (D-877): the hit area grows, not the control. Flutter's androidTapTargetGuideline reads the semantics
// rects, so a control that only LOOKS big (or small) is judged by what a finger can hit.
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/core/theme/palette.dart';
import 'package:codecore/providers/karaoke_providers.dart' show karaokeButtonVisibleProvider;
import 'package:codecore/services/online/net/update_checker.dart';
import 'package:codecore/ui/screens/import/import_intro_sheet.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_view.dart';
import 'package:codecore/ui/screens/settings/accent_picker.dart';
import 'package:codecore/ui/screens/settings/whats_new_page.dart';
import 'package:codecore/ui/widgets/karaoke_sheet.dart';
import 'package:codecore/ui/widgets/segmented_blocks.dart';
import 'package:codecore/ui/widgets/speed_button.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/data/db/app_database.dart' show Track, TracksCompanion;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  /// Pumps [child] on a phone and checks the guideline; [after] adds measurements.
  Future<void> check(
    WidgetTester tester,
    Widget child, {
    List<Override> overrides = const [],
    Future<void> Function(Harness h)? before,
    int tracks = 0,
    Finder? only,
  }) async {
    debugIsDesktopOverride = false; // the phone floor is 48 dp; the desktop one is 36 (D-720)
    addTearDown(() => debugIsDesktopOverride = null);
    final sem = tester.ensureSemantics();
    try {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: tracks);
      await before?.call(h);
      await h.pump(tester, Scaffold(body: Material(type: MaterialType.transparency, child: Center(child: child))), extraOverrides: overrides);
      await tester.pump(const Duration(milliseconds: 500));
      if (only == null) {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } else {
        // A read-only URL field on the same sheet is long-press only: judge the button alone.
        final r = tester.getSemantics(only).rect;
        expect(r.shortestSide, greaterThanOrEqualTo(48));
      }
      await h.dispose(tester);
    } finally {
      sem.dispose();
    }
  }

  testWidgets('accent swatches: 48 dp hit boxes, the painted circle stays 40', (tester) async {
    await check(
      tester,
      AccentPicker(theme: AppThemeId.notte, selected: CcAccent.values.first, onSelected: (_) {}),
    );
  });

  testWidgets('speed chip «1×» on the player', (tester) async {
    await check(tester, const SpeedButton());
  });

  testWidgets('Karaoke microphone', (tester) async {
    await check(
      tester,
      const KaraokeButton(),
      overrides: [karaokeButtonVisibleProvider.overrideWithValue(true)],
    );
  });

  testWidgets('lyrics lines (tap to seek)', (tester) async {
    final lrc = [
      for (var i = 0; i < 6; i++) '[0:${(i * 5 + 5).toString().padLeft(2, '0')}.00]Line $i',
    ].join('\n');
    late Track track;
    await check(
      tester,
      Builder(builder: (_) => SizedBox(height: 600, child: LyricsView(track: track))),
      tracks: 1,
      before: (h) async {
        track = (await tester.runAsync(() async {
          await (h.db.update(h.db.tracks)).write(TracksCompanion(lyricsSynced: Value(lrc)));
          return h.db.select(h.db.tracks).getSingle();
        }))!;
      },
    );
  });

  testWidgets('Includi/Escludi and the theme editor «Semplice/Avanzata» (shared SegmentedBlocks)', (tester) async {
    await check(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedBlocks<bool>(
            items: const [BlockItem(value: false, label: 'Includi'), BlockItem(value: true, label: 'Escludi')],
            selected: false,
            onChanged: (_) {},
          ),
          SegmentedBlocks<bool>(
            items: const [
              BlockItem(value: false, icon: Icons.palette_outlined, label: 'Semplice'),
              BlockItem(value: true, icon: Icons.tune, label: 'Avanzata'),
            ],
            selected: false,
            onChanged: (_) {},
          ),
        ],
      ),
    );
  });

  testWidgets('«Scegli file» of the Exportify import', (tester) async {
    await check(tester, const ImportIntroSheet(), only: find.widgetWithText(FilledButton, 'Scegli file'));
  });

  testWidgets('«Inizia» of the release notes', (tester) async {
    await check(tester, const WhatsNewPage(info: UpdateInfo(version: '9.9.9', url: 'https://example.invalid')));
  });

  testWidgets('name fields are at least 48 dp (theme minHeight)', (tester) async {
    final sem = tester.ensureSemantics();
    try {
      final h = await Harness.create(tester, tracks: 0);
      await h.pump(tester, const Scaffold(body: Center(child: TextField(decoration: InputDecoration(hintText: 'Nome')))));
      expect(tester.getSize(find.byType(TextField)).height, greaterThanOrEqualTo(48));
      await h.dispose(tester);
    } finally {
      sem.dispose();
    }
  });
}
