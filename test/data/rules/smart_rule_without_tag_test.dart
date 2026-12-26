import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/rules/rule_parser.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/screens/smart/smart_playlist_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_harness.dart';

/// Rules saved before the labels went away (260.2): `tag:` is now a field like any unknown one.
void main() {
  // Stored as an older version wrote them: `create` would rewrite them.
  Future<SmartPlaylist> saved(AppDatabase db, String rules) async {
    final id = await db.into(db.smartPlaylists).insert(
        SmartPlaylistsCompanion.insert(name: 'Old', rules: rules, createdAt: 1));
    return (db.select(db.smartPlaylists)..where((p) => p.id.equals(id))).getSingle();
  }

  for (final rules in ['tag:gym', '-tag:gym', 'tag:gym genre:rock']) {
    testWidgets('«$rules» opens, warns, and stays as saved', (tester) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 4);
      final repo = SmartPlaylistRepository(h.db, TrackRepository(h.db));
      final logged = <String>[];
      final old = debugPrint;
      debugPrint = (m, {wrapWidth}) => logged.add(m ?? '');
      late SmartPlaylist p;
      late int matched, all;
      await tester.runAsync(() async {
        p = await saved(h.db, rules);
        matched = (await repo.watchTracks(p).first).length;
        await repo.watchTracks(p).first;
        all = (await h.db.select(h.db.tracks).get()).length;
      });
      debugPrint = old;

      // `-tag:x` takes the whole library: accepted by the user.
      expect(matched, rules == '-tag:gym' ? all : 0);
      expect(logged.where((m) => m.contains('smart playlist ${p.id} ')), hasLength(1), reason: 'once per run');
      expect(logged.any((m) => m.contains('gym')), isFalse, reason: 'never the rule text');
      expect(parseRules(rules).warnings.map((w) => w.kind), contains(RuleWarningKind.unknownField));

      await h.pump(tester, SmartPlaylistEditor(existing: p));
      await tester.pump(const Duration(milliseconds: 400));
      final warning = lookupAppLocalizations(const Locale('it')).ruleWarning('tag:gym');
      expect(warning, contains('«tag:gym»'));
      expect(find.text(warning), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect((await tester.runAsync(() => repo.get(p.id)))!.rules, rules);
      await h.dispose(tester);
    });
  }
}
