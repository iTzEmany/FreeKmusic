// The bar shows the progress the item carries (`ResumeItem.progress`):
// queue = index/length, album/playlist = last track reached, track/podcast = resume position.
// No bar without progress (radio, daylist not playing).
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/home_sections.dart';
import 'package:codecore/data/repositories/library_entries.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/providers/resume_providers.dart';
import 'package:codecore/ui/screens/home/resume_rows.dart';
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

/// The value of every progress bar, in item order.
List<double> _bars(WidgetTester tester) => [
  for (final b in tester.widgetList<LinearProgressIndicator>(find.byType(LinearProgressIndicator)))
    b.value!,
];

ResumeItem _item(ResumeArea a, Track t, {int at = 1}) => ResumeItem(a, at, track: t, progress: trackResumeFraction(t));

void main() {
  const playlist = Playlist(id: 1, name: 'Mix', createdAt: 0, uuid: 'u1', updatedAt: 0);

  Future<List<double>> barsOf(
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
    final r = _bars(tester);
    await h.dispose(tester);
    return r;
  }

  testWidgets('the bar shows the item progress; no progress, no bar', (tester) async {
    expect(await barsOf(tester, (_) => [ResumeItem(ResumeArea.album, 1, entry: _album, progress: .4)]), [closeTo(.4, 1e-9)]);
    expect(
      await barsOf(tester, (_) => [ResumeItem(ResumeArea.playlist, 1, entry: const PlaylistEntry(PlaylistSummary(playlist, 3)), progress: 0)]),
      isEmpty,
    );
    expect(await barsOf(tester, (_) => [ResumeItem(ResumeArea.radio, 1, radio: _radio())]), isEmpty);
    expect(await barsOf(tester, (_) => [const ResumeItem(ResumeArea.daylist, 1)]), isEmpty);
  });

  testWidgets('a track of 20 min or more and a podcast episode: progress = resumePositionMs / played part', (tester) async {
    Track longTrack(Track t) => t.copyWith(durationMs: 30 * 60000, resumePositionMs: const Value(10 * 60000));
    final r1 = await barsOf(tester, (t) => [_item(ResumeArea.track, longTrack(t[0]))]);
    expect(r1.single, closeTo(1 / 3, 1e-9));
    final r2 = await barsOf(
      tester,
      (t) => [_item(ResumeArea.podcast, longTrack(t[1]).copyWith(kind: 1, resumePositionMs: const Value(15 * 60000)))],
    );
    expect(r2.single, closeTo(0.5, 1e-9));
    // The saved position is absolute in the file: a trim shifts the start.
    final r3 = await barsOf(
      tester,
      (t) => [
        _item(ResumeArea.track, longTrack(t[2]).copyWith(trimStartMs: const Value(10 * 60000), resumePositionMs: const Value(20 * 60000))),
      ],
    );
    expect(r3.single, closeTo(0.5, 1e-9));
  });

  testWidgets('the playing queue 3 of 10 shows 0.3, not the track position', (tester) async {
    final r = await barsOf(
      tester,
      (t) => [
        ResumeItem(
          ResumeArea.track,
          1 << 62,
          track: t[0].copyWith(durationMs: 100000, resumePositionMs: const Value(25000)),
          queueIndex: 2,
          queueLength: 10,
          progress: .3,
        ),
      ],
    );
    expect(r.single, closeTo(0.3, 1e-9));
  });

  testWidgets('every item with a position has its own bar', (tester) async {
    final r = await barsOf(tester, (t) {
      Track p(Track x, int at) => x.copyWith(durationMs: 100000, resumePositionMs: Value(at));
      return [
        _item(ResumeArea.track, p(t[0], 50000), at: 3),
        _item(ResumeArea.track, p(t[1], 25000), at: 2),
        _item(ResumeArea.track, t[2]),
      ];
    });
    expect(r, [closeTo(0.5, 1e-9), closeTo(0.25, 1e-9)]);
  });
}
