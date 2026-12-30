// Desktop Home: two columns only where the left one shows its title and shortcuts whole (real fonts).
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/radio_repository.dart';
import 'package:codecore/providers/radio_providers.dart';
import 'package:codecore/ui/screens/home/home_blocks.dart';
import 'package:codecore/ui/screens/home/home_screen.dart';
import 'package:codecore/ui/screens/home/resume_rows.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test_shots/support/shot_harness.dart' show loadFonts;
import '../support/app_harness.dart';
import '../support/wait_until.dart';

void main() {
  setUpAll(loadFonts);

  // Window, sidebar, language, two columns expected.
  for (final (window, sidebar, lang, columns) in const [
    (840.0, 72.0, 'it', false),
    (1100.0, 240.0, 'it', true),
    (1440.0, 240.0, 'it', true),
    (1280.0, 240.0, 'de', true),
    (1100.0, 240.0, 'de', false),
    (1440.0, 240.0, 'de', true),
  ]) {
    testWidgets('$lang, window $window: title on one line and shortcuts whole', (t) async {
      t.view.physicalSize = Size(window, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final h = await Harness.create(t, tracks: 4, radio: true);
      await t.runAsync(() async {
        // Something to resume, or the right column is empty.
        await h.db.update(h.db.tracks).write(const TracksCompanion(resumePositionMs: Value(60000), lastPlayedAt: Value(1000)));
        for (var i = 0; i < 5; i++) {
          await RadioRepository(h.db).save(RadioStation(id: 's$i', name: 'Radio $i', streamUrl: 'http://radio.test/$i'));
        }
      });
      await h.pump(
        t,
        Row(children: [SizedBox(width: sidebar), const Expanded(child: HomeScreen())]),
        locale: Locale(lang),
        extraOverrides: [radioRefreshProvider.overrideWithValue(() async => false)],
      );
      final title = find.descendant(of: find.byType(ShuffleHero), matching: find.byType(RichText)).first;
      final saved = find.textContaining(lang == 'it' ? '5 radio salvate' : '5 gespeicherte Sender');
      await pumpUntil(t, () => saved.evaluate().isNotEmpty && find.byType(ResumeList).evaluate().isNotEmpty);
      await t.pump(const Duration(milliseconds: 300));

      expect(t.getSize(title).height, lessThan(45), reason: 'one line of the 28 px title');
      for (final e in find.descendant(of: find.byType(ShortcutsRow), matching: find.byType(RichText)).evaluate()) {
        final p = e.renderObject! as RenderParagraph;
        expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
      }
      final side = t.getTopLeft(find.byType(ResumeList)).dx > t.getTopRight(find.byType(ShortcutsRow)).dx - 1;
      expect(side, columns);
      await h.dispose(t);
    });
  }
}
