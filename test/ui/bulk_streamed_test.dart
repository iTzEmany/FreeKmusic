import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/external_share_provider.dart';
import 'package:codecore/ui/widgets/bulk_actions.dart';
import 'package:codecore/ui/widgets/track_actions.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_share.dart';

/// Selection of streamed and mixed rows (I-07): favourites, share, playlist, queue (R-302..R-306).
void main() {
  late Harness h;
  late List<Track> picked; // 0,1 local; 2,3 saved streams, in this pick order
  late FakeShare share;
  late List<TrackActionGroup> groups;

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> open(WidgetTester tester, {int locals = 2}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: locals);
    for (var i = 0; i < 2; i++) {
      await h.db.into(h.db.tracks).insert(TracksCompanion.insert(
        path: 'stream:youtube:vid$i', title: 'Stream $i', albumKey: 'stream|vid$i', format: '', sizeBytes: 0,
        mtimeMs: 0, addedAt: 10 + i, kind: const Value(2), saved: const Value(true)));
    }
    picked = (await tester.runAsync(() => (h.db.select(h.db.tracks)..orderBy([(t) => OrderingTerm.asc(t.id)])).get()))!;
    share = FakeShare();
    await h.pump(
      tester,
      Consumer(
        builder: (c, ref, _) => Scaffold(
          body: TextButton(
            onPressed: () => groups = bulkActions(c, ref, picked, const BulkContext(), done: () {}),
            child: const Text('open'),
          ),
        ),
      ),
      extraOverrides: [externalShareProvider.overrideWithValue(share)],
    );
    await tester.tap(find.text('open'));
    await tester.pump();
  }

  /// Runs the action with [label], as a tap in the menu would.
  Future<void> act(WidgetTester tester, String label) async {
    final a = [for (final g in groups) ...g.actions].firstWhere((a) => a.label == label);
    a.run(); // not awaited: the playlist action waits for its sheet
    await settle(tester);
  }

  Future<List<bool>> favs(WidgetTester tester) async => [
    for (final t in (await tester.runAsync(() => TrackRepository(h.db).getByIds([for (final t in picked) t.id])))!)
      t.isFavorite,
  ];

  testWidgets('mixed pick: favourites reach all four, then «Togli» takes them off (R-302, R-306)', (tester) async {
    await open(tester);
    await act(tester, 'Aggiungi ai preferiti');
    expect(await favs(tester), [true, true, true, true]);
    await h.dispose(tester);

    await open(tester);
    await tester.runAsync(() => TrackRepository(h.db).setFavoriteMany([for (final t in picked) t.id], true));
    picked = (await tester.runAsync(() => TrackRepository(h.db).getByIds([for (final t in picked) t.id])))!;
    await tester.tap(find.text('open'));
    await tester.pump();
    await act(tester, 'Togli dai preferiti');
    expect(await favs(tester), [false, false, false, false]);
    await h.dispose(tester);
  });

  testWidgets('share: one call with the four rows in pick order (R-303)', (tester) async {
    await open(tester);
    await act(tester, 'Condividi');
    final text = share.texts.single;
    final at = [for (final t in ['Song 0', 'Song 1', 'Stream 0', 'Stream 1']) text.indexOf(t)];
    expect(at.every((i) => i >= 0), isTrue, reason: text);
    expect([...at]..sort(), at);
    await h.dispose(tester);
  });

  testWidgets('only streamed rows: playlist takes them in order at the end of the chosen one (R-304)', (tester) async {
    await open(tester, locals: 0);
    final repo = PlaylistRepository(h.db);
    final pid = (await tester.runAsync(() => repo.create('Mix')))!;
    await act(tester, 'Aggiungi a playlist…');
    await settle(tester);
    await tester.tap(find.text('Mix'));
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await settle(tester);
    final rows = (await tester.runAsync(() => (h.db.select(h.db.playlistTracks)
      ..where((t) => t.playlistId.equals(pid))
      ..orderBy([(t) => OrderingTerm.asc(t.position)])).get()))!;
    expect([for (final r in rows) r.trackId], [for (final t in picked) t.id]);
    await h.dispose(tester);
  });

  testWidgets('queue: the four rows go in order after the current one (R-305)', (tester) async {
    await open(tester);
    await tester.runAsync(() => h.handler.playQueue([picked[0].id], 0));
    await act(tester, 'Aggiungi in coda');
    expect(h.handler.queueIds, [picked[0].id, ...[for (final t in picked) t.id]]);
    await h.dispose(tester);
  });
}
