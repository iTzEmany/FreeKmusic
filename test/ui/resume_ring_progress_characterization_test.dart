// Flipped by F-1570/F-1572 (fase 247)
// Characterization test (phase 243.3): pins what the «Riprendi» ring shows as progress today.
// The ring of the middle tile is filled from `resumePositionMs` of the item's track only:
// album, playlist, radio and daylist have no track, so no progress; the playing queue has a
// track, so it shows that track's resume position (0 when it has none), not index/length.
// A side tile always draws 0. F-1570/F-1572 (queue = index/length, album/playlist = last track).
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/home_sections.dart';
import 'package:codecore/data/repositories/library_entries.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/providers/resume_providers.dart';
import 'package:codecore/ui/screens/home/resume_rows.dart';
import 'package:codecore/ui/widgets/broken_ring_painter.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

SavedRadio _radio() => SavedRadio(
  stationId: 'r',
  name: 'Radio X',
  streamUrl: 'u',
  homepage: '',
  faviconUrl: '',
  countryCode: '',
  state: '',
  tags: '',
  codec: '',
  bitrate: 0,
  hls: false,
  position: 0,
  addedAt: 1,
  lastPlayedAt: 1,
  unreachable: false,
);

final _album = AlbumEntry(
  AlbumSummary(
    albumKey: 'artist|album 1',
    title: 'Album 1',
    artist: 'Artist',
    variousArtists: false,
    trackCount: 2,
    durationMs: 1,
    year: null,
    coverKey: null,
    lastPlayedAt: null,
  ),
);

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

/// The progress of every ring painter, in tile order (the middle tile is first).
List<double> _rings(WidgetTester tester) => [
  for (final c in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
    if (c.painter is BrokenRingPainter) (c.painter! as BrokenRingPainter).progress,
];

void main() {
  const playlist = Playlist(id: 1, name: 'Mix', createdAt: 0, uuid: 'u1', updatedAt: 0);

  Future<List<double>> ringOf(
    WidgetTester tester,
    List<ResumeItem> Function(List<Track> t) make,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    final t = (await tester.runAsync(
      () => (h.db.select(h.db.tracks)..orderBy([(t) => OrderingTerm.asc(t.id)])).get(),
    ))!;
    await h.pump(
      tester,
      const SingleChildScrollView(child: ResumeList()),
      extraOverrides: <Override>[resumeItemsProvider.overrideWithValue(make(t))],
    );
    await _settle(tester);
    final r = _rings(tester);
    await h.dispose(tester);
    return r;
  }

  testWidgets('album, playlist, queue (no saved position), radio: the ring is empty', (tester) async {
    expect(await ringOf(tester, (_) => [ResumeItem(ResumeArea.album, 1, entry: _album)]), [0.0]);
    expect(
      await ringOf(tester, (_) => [ResumeItem(ResumeArea.playlist, 1, entry: const PlaylistEntry(PlaylistSummary(playlist, 3)))]),
      [0.0],
    );
    expect(
      await ringOf(tester, (t) => [ResumeItem(ResumeArea.track, 1 << 62, track: t[0], queueIndex: 3, queueLength: 10)]),
      [0.0], // today 3/10 does not move the ring
    );
    expect(await ringOf(tester, (_) => [ResumeItem(ResumeArea.radio, 1, radio: _radio())]), [0.0]);
    expect(await ringOf(tester, (_) => [const ResumeItem(ResumeArea.daylist, 1)]), [0.0]);
  });

  testWidgets('a track of 20 min or more and a podcast episode: progress = resumePositionMs / played part', (tester) async {
    Track longTrack(Track t) => t.copyWith(durationMs: 30 * 60000, resumePositionMs: const Value(10 * 60000));
    final r1 = await ringOf(tester, (t) => [ResumeItem(ResumeArea.track, 1, track: longTrack(t[0]))]);
    expect(r1.single, closeTo(1 / 3, 1e-9));
    final r2 = await ringOf(
      tester,
      (t) => [ResumeItem(ResumeArea.podcast, 1, track: longTrack(t[1]).copyWith(kind: 1, resumePositionMs: const Value(15 * 60000)))],
    );
    expect(r2.single, closeTo(0.5, 1e-9));
    // The saved position is absolute in the file: a trim shifts the start.
    final r3 = await ringOf(
      tester,
      (t) => [
        ResumeItem(
          ResumeArea.track,
          1,
          track: longTrack(t[2]).copyWith(trimStartMs: const Value(10 * 60000), resumePositionMs: const Value(20 * 60000)),
        ),
      ],
    );
    expect(r3.single, closeTo(0.5, 1e-9));
  });

  testWidgets('the playing queue with a track that has a saved position shows that position', (tester) async {
    final r = await ringOf(
      tester,
      (t) => [
        ResumeItem(
          ResumeArea.track,
          1 << 62,
          track: t[0].copyWith(durationMs: 100000, resumePositionMs: const Value(25000)),
          queueIndex: 3,
          queueLength: 10,
        ),
      ],
    );
    expect(r.single, closeTo(0.25, 1e-9)); // not 0.3 (index/length)
  });

  testWidgets('side tiles draw 0 even when their item has a position', (tester) async {
    final r = await ringOf(tester, (t) {
      Track p(Track x) => x.copyWith(durationMs: 100000, resumePositionMs: const Value(50000));
      return [
        ResumeItem(ResumeArea.track, 3, track: p(t[0])),
        ResumeItem(ResumeArea.track, 2, track: p(t[1])),
        ResumeItem(ResumeArea.track, 1, track: p(t[2])),
      ];
    });
    // One ring (the middle tile) is filled, every side tile draws 0.
    expect(r.length, greaterThan(1));
    expect(r.where((p) => p > 0), [closeTo(0.5, 1e-9)]);
  });
}
