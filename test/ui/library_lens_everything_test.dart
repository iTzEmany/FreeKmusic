// Fase 263.6: the lens looks in everything saved, grouped by kind.
import 'dart:async';

import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/data/repositories/radio_repository.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/ui/screens/library/library_results.dart';
import 'package:codecore/ui/screens/library/search_section_screen.dart';
import 'package:codecore/ui/widgets/async_body.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/results_host.dart';
import '../support/search_input.dart';
import '../support/wait_until.dart';

void main() {
  Future<Harness> create(WidgetTester t) async {
    t.view.physicalSize = const Size(400, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 2);
    await SmartPlaylistRepository(h.db, TrackRepository(h.db)).create(name: 'Zèta Smart', rules: 'anno:2000');
    await PodcastRepository(h.db).subscribe('https://example.test/feed',
        const PodcastFeed(title: 'Zeta Cast', author: 'A', episodes: []), now: 0);
    await RadioRepository(h.db).save(const RadioStation(id: 'z', name: 'Zeta FM', streamUrl: 'http://radio.test/z'));
    await h.db.into(h.db.tracks).insert(TracksCompanion.insert(
        path: '/m/z.mp3', title: 'Zeta Other', albumKey: 'a|b', format: 'mp3', sizeBytes: 1, mtimeMs: 1,
        addedAt: 9, genre: const Value('Jazz')));
    // The lens searches the computed genres: jazz renamed by the user.
    final picks = GenrePickRepository(h.db);
    await picks.refresh();
    await picks.rename('jazz', 'Zetacore');
    return h;
  }

  Finder found(String s) => find.descendant(of: find.byType(LibraryResults), matching: find.text(s));

  testWidgets('smart playlists, genres, podcasts and radios are found by name, accents ignored', (t) async {
    final h = await create(t);
    await h.pump(t, const ResultsHost());
    typeSearch(t, 'zeta');
    await t.pump();
    await indexReady(t);
    await pumpUntil(t, () => ['Zèta Smart', 'Zetacore', 'Zeta Cast', 'Zeta FM'].every((s) => found(s).evaluate().isNotEmpty),
        reason: 'the four new kinds');
    for (final group in ['Brani', 'Playlist', 'Generi', 'Podcast', 'Radio']) {
      expect(found(group), findsOneWidget, reason: group);
    }
    expect(find.text('Tutti'), findsNWidgets(5), reason: 'every group has its «Tutti»');
    expect(found('Nessun risultato in libreria'), findsNothing);
    await h.dispose(t);
  });

  for (final (kind, name) in [
    (SearchSectionKind.playlists, 'Zèta Smart'),
    (SearchSectionKind.genres, 'Zetacore'),
    (SearchSectionKind.podcasts, 'Zeta Cast'),
    (SearchSectionKind.radios, 'Zeta FM'),
  ]) {
    testWidgets('«Tutti» of ${kind.name} lists the match', (t) async {
      final h = await create(t);
      await h.pump(t, SearchSectionScreen(text: 'zeta', kind: kind));
      await pumpUntil(t, () => find.text(name).evaluate().isNotEmpty, reason: kind.name);
      await h.dispose(t);
    });
  }

  testWidgets('each «Tutti» is spoken with its group', (t) async {
    final sem = t.ensureSemantics();
    final h = await create(t);
    await h.pump(t, const ResultsHost());
    typeSearch(t, 'zeta');
    await t.pump();
    await indexReady(t);
    await pumpUntil(t, () => found('Zèta Smart').evaluate().isNotEmpty && found('Zetacore').evaluate().isNotEmpty,
        reason: 'results');
    for (final group in ['Brani', 'Playlist', 'Generi', 'Podcast', 'Radio']) {
      expect(find.bySemanticsLabel('Tutti: $group'), findsOneWidget, reason: group);
    }
    await h.dispose(t);
    sem.dispose();
  });

  testWidgets('the searched letters are underlined in every group, the spoken text stays plain', (t) async {
    final h = await create(t);
    await h.pump(t, const ResultsHost());
    typeSearch(t, 'zeta');
    await t.pump();
    await indexReady(t);
    const names = ['Zèta Smart', 'Zetacore', 'Zeta Cast', 'Zeta FM'];
    await pumpUntil(t, () => names.every((s) => found(s).evaluate().isNotEmpty), reason: 'results');
    for (final name in names) {
      final text = t.widget<Text>(found(name));
      final marked = <String>[];
      text.textSpan?.visitChildren((s) {
        if (s is TextSpan && s.style?.decoration == TextDecoration.underline) marked.add(s.text!);
        return true;
      });
      expect(marked, [name.substring(0, 4)], reason: name);
      expect(text.semanticsLabel, name);
    }
    await h.dispose(t);
  });

  testWidgets('while the index is built: a skeleton, never «no results»', (t) async {
    final h = await create(t);
    final never = Completer<Never>();
    await h.pump(t, const ResultsHost(),
        extraOverrides: [searchIndexProvider.overrideWith((ref) => never.future)]);
    typeSearch(t, 'qqqq');
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(RowsLoading), findsOneWidget);
    expect(found('Nessun risultato in libreria'), findsNothing);
    await h.dispose(t);
  });
}
