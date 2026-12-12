import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'dart:io' show Directory;

import 'package:codecore/providers/external_share_actions.dart';
import 'package:codecore/providers/external_share_provider.dart';
import 'package:codecore/ui/widgets/bulk_actions.dart';
import 'package:codecore/ui/widgets/track_actions.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:codecore/providers/keep_offline_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_share.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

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

  Future<void> open(WidgetTester tester, {int locals = 2, int streams = 2, List<Override> extra = const []}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: locals);
    for (var i = 0; i < streams; i++) {
      await h.db.into(h.db.tracks).insert(TracksCompanion.insert(
        path: 'stream:youtube:vid$i', title: 'Stream $i', albumKey: 'stream|vid$i', format: '', sizeBytes: 0,
        mtimeMs: 0, addedAt: 10 + i, kind: const Value(2), saved: const Value(true)));
    }
    picked = (await tester.runAsync(() => (h.db.select(h.db.tracks)..orderBy([(t) => OrderingTerm.asc(t.id)])).get()))!;
    // Pick order is not id order, so a sort by id would fail the order tests.
    picked = locals == 2 && streams == 2
        ? [picked[2], picked[0], picked[3], picked[1]]
        : picked.reversed.toList();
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
      extraOverrides: [externalShareProvider.overrideWithValue(share), ...extra],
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

  testWidgets('mixed pick: favourites reach all four, then «Rimuovi» takes them off (R-302, R-306)', (tester) async {
    await open(tester);
    await act(tester, 'Aggiungi ai preferiti');
    expect(await favs(tester), [true, true, true, true]);
    await h.dispose(tester);

    await open(tester);
    await tester.runAsync(() => TrackWriteRepository(h.db).setFavoriteMany([for (final t in picked) t.id], true));
    picked = (await tester.runAsync(() => TrackRepository(h.db).getByIds([for (final t in picked) t.id])))!;
    await tester.tap(find.text('open'));
    await tester.pump();
    await act(tester, 'Rimuovi dai preferiti');
    expect(await favs(tester), [false, false, false, false]);
    await h.dispose(tester);
  });

  testWidgets('share: one call with the four rows in pick order (R-303)', (tester) async {
    // The text path on every host: Windows and Android would share a card image instead.
    await open(tester, extra: [
      externalShareActionsProvider.overrideWith((ref) => ExternalShareActions(
            ref.watch(externalShareProvider), () async => Directory.systemTemp, canShareFiles: false)),
    ]);
    await act(tester, 'Condividi');
    final text = share.texts.single;
    final at = [for (final t in picked) text.indexOf(t.title)];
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
    await tester.runAsync(() => h.handler.playQueue([QueueId(picked[0].id)], 0));
    await act(tester, 'Aggiungi in coda');
    expect(h.handler.queueIds, [picked[0].id, ...[for (final t in picked) t.id]]);
    await h.dispose(tester);
  });

  testWidgets('local-only selection has no «Condividi» (R100)', (tester) async {
    await open(tester, streams: 0);
    expect([for (final g in groups) ...g.actions].where((a) => a.label == 'Condividi'), isEmpty);
    await h.dispose(tester);
  });

  testWidgets('mixed pick: playlist gets locals and streams in pick order (R-304, R-306)', (tester) async {
    await open(tester);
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

  testWidgets('mixed pick: «Scarica» acts only on the streamed rows (R-306)', (tester) async {
    List<Track>? got;
    await open(tester, extra: [
      keepOfflineProvider.overrideWithValue((tracks) async {
        got = tracks.toList();
        return got!.length;
      }),
      keepOfflineMeteredAskProvider.overrideWithValue((_) async => null),
    ]);
    await act(tester, 'Scarica');
    expect([for (final t in got!) t.title], ['Stream 0', 'Stream 1']);
    await h.dispose(tester);
  });
}
