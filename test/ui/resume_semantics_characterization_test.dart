// Characterization test (phase 230.1): pins today's behaviour of Home «Riprendi».
// - what a screen reader reads for each kind of item: «area, title, subtitle»
//   (the radio and daylist say their type once), and where a tap goes;
// - the order of `recentResumeItems` on a fixed input (limit 8, the playing queue
//   always first, no second Daylist item next to the Daylist card);
// - every tap target is at least 48 dp.
// Since D-1446 (carousel) one tap acts on any item.
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/home_sections.dart';
import 'package:codecore/data/repositories/library_entries.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/providers/daylist_providers.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show PlayContext, playContextProvider;
import 'package:codecore/providers/resume_providers.dart';
import 'package:codecore/ui/screens/home/resume_carousel.dart';
import 'package:codecore/ui/screens/home/resume_rows.dart';
import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/resume_card.dart';
import '../support/app_harness.dart';

/// Taps reach the controller: a spy keeps them off the audio engine.
class _CtrlSpy implements PlayerController {
  final calls = <String>[];
  @override
  Future<void> playFromList(List<Track> snapshot, int index, {PlayContext? context, Object? listKey}) async =>
      calls.add('playFromList:${snapshot.map((t) => t.title).join('|')}@$index');
  @override
  Future<void> togglePlayPause() async => calls.add('togglePlayPause');
  @override
  Future<void> playStations(List<RadioStation> stations, int index, {PlayContext? context}) async =>
      calls.add('playStations:${stations.map((s) => s.name).join('|')}@$index/${context?.kind.name}');
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _DaylistSpy implements DaylistActions {
  int played = 0;
  @override
  Future<void> play({int? startIndex}) async => played++;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

SavedRadio _radio(String name, int lastPlayedAt) => SavedRadio(
  stationId: name,
  name: name,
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
  lastPlayedAt: lastPlayedAt,
  unreachable: false,
);

AlbumEntry _album(String key, String title, {int? lastPlayedAt}) => AlbumEntry(
  AlbumSummary(
    albumKey: key,
    title: title,
    artist: 'Artist',
    variousArtists: false,
    trackCount: 2,
    durationMs: 1,
    year: null,
    coverKey: null,
    lastPlayedAt: lastPlayedAt,
  ),
);

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

/// Brings the item to the leading place, as a swipe would.
Future<void> _lead(WidgetTester tester, String key) async {
  final card = resumeCard(key);
  final scroll = Scrollable.of(tester.element(card), axis: Axis.horizontal).position;
  for (var i = 0; i < 8 && tester.getTopLeft(card).dx.round() != 16; i++) {
    final dir = tester.getTopLeft(card).dx > 16 ? 1 : -1;
    scroll.jumpTo((scroll.pixels + dir * kResumeStride).clamp(0, scroll.maxScrollExtent));
    await _settle(tester);
  }
}

Future<List<Track>> _tracks(WidgetTester tester, Harness h) async => (await tester.runAsync(
  () => (h.db.select(h.db.tracks)..orderBy([(t) => OrderingTerm.asc(t.id)])).get(),
))!;

void main() {
  const playlist = Playlist(id: 1, name: 'Mix', createdAt: 0, uuid: 'u1', updatedAt: 0);

  // The items, leading first; the keys are the ones ResumeList gives.
  Future<(Harness, _CtrlSpy, _DaylistSpy)> openRing(
    WidgetTester tester, {
    PlayContext? source,
    bool spy = true,
  }) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    final t = await _tracks(tester, h);
    final episode = t[2].copyWith(kind: 1, resumePositionMs: const Value(60000));
    final items = [
      ResumeItem(ResumeArea.track, 1 << 62, track: t[0], queueIndex: 1, queueLength: 4),
      ResumeItem(ResumeArea.album, 90, entry: _album('artist|album 1', 'Album 1')),
      ResumeItem(ResumeArea.playlist, 80, entry: const PlaylistEntry(PlaylistSummary(playlist, 3))),
      ResumeItem(ResumeArea.radio, 70, radio: _radio('Radio X', 70)),
      ResumeItem(ResumeArea.daylist, 60),
      ResumeItem(ResumeArea.podcast, 50, track: episode),
      ResumeItem(ResumeArea.track, 40, track: t[3]),
    ];
    final ctrl = _CtrlSpy();
    final day = _DaylistSpy();
    await h.pump(
      tester,
      const SingleChildScrollView(child: ResumeList()),
      extraOverrides: <Override>[
        resumeItemsProvider.overrideWithValue(items),
        // The detail screens need the real controller.
        if (spy) playerControllerProvider.overrideWithValue(ctrl),
        daylistActionsProvider.overrideWithValue(day),
        playContextProvider.overrideWithValue(source),
      ],
    );
    await _settle(tester);
    return (h, ctrl, day);
  }

  String label(WidgetTester tester, String key) => tester.getSemantics(resumeCard(key)).label;

  testWidgets('each kind of item reads «area, title, subtitle»', (tester) async {
    final sem = tester.ensureSemantics();
    final (h, _, _) = await openRing(tester);
    expect(label(tester, 'resume-track'), 'Brano, Song 0, Brano 2 di 4');
    expect(label(tester, 'resume-album'), 'Album, Album 1, Artist');
    expect(label(tester, 'resume-playlist'), 'Playlist, Mix, 3 brani');
    expect(label(tester, 'resume-radio'), 'Radio, Radio X');
    expect(label(tester, 'resume-daylist'), 'Daylist, Daylist');
    expect(label(tester, 'resume-podcast'), 'Podcast, Song 2, Artist, riprendi da 1:00, mancano 3 min');
    // A track left in the middle says how long is left; a plain one names its artist.
    expect(label(tester, 'resume-track-1'), 'Brano, Song 3, Artist');
    await h.dispose(tester);
    sem.dispose();
  });

  testWidgets('the playing queue names its source when it has one', (tester) async {
    final sem = tester.ensureSemantics();
    final (h, _, _) = await openRing(tester, source: const PlayContext(PlayContextKind.album, 'Album 1'));
    expect(label(tester, 'resume-track'), 'Brano, Song 0, Album 1: brano 2 di 4');
    await h.dispose(tester);
    sem.dispose();
  });

  testWidgets('a tap goes where it goes today, per kind', (tester) async {
    final (h, ctrl, day) = await openRing(tester);
    Future<void> tap(String key) async {
      await _lead(tester, key);
      await tester.tap(resumeCard(key));
      await _settle(tester);
    }

    await tap('resume-track'); // the queue: pause/resume, never a restart
    expect(ctrl.calls, ['togglePlayPause']);
    await tap('resume-track-1'); // a track: plays it alone
    expect(ctrl.calls.last, 'playFromList:Song 3@0');
    await tap('resume-podcast'); // an episode: plays it alone
    expect(ctrl.calls.last, 'playFromList:Song 2@0');
    await tap('resume-radio');
    expect(ctrl.calls.last, 'playStations:Radio X@0/radio');
    await tap('resume-daylist');
    expect(day.played, 1);
    expect(ctrl.calls, hasLength(4)); // nothing else reached the controller
    await h.dispose(tester);
  });

  testWidgets('the album item opens that album', (tester) async {
    final (h, _, _) = await openRing(tester, spy: false);
    await _lead(tester, 'resume-album');
    await tester.tap(resumeCard('resume-album'));
    await _settle(tester);
    expect(find.byType(AlbumDetailScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the playlist item opens that playlist', (tester) async {
    final (h, _, _) = await openRing(tester, spy: false);
    await _lead(tester, 'resume-playlist');
    await tester.tap(resumeCard('resume-playlist'));
    await _settle(tester);
    expect(find.byType(PlaylistDetailScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('every tap target is at least 48 dp', (tester) async {
    final (h, _, _) = await openRing(tester);
    for (final key in ['track', 'album', 'playlist', 'radio', 'daylist', 'podcast', 'track-1']) {
      final s = tester.getSize(resumeCard('resume-$key'));
      expect(s.width, greaterThanOrEqualTo(48), reason: key);
      expect(s.height, greaterThanOrEqualTo(48), reason: key);
    }
    await h.dispose(tester);
  });

  group('recentResumeItems order', () {
    // Fixed input: 12 tracks, the queue plays t0 from a library list.
    Future<(Harness, List<String> Function({bool daylist, PlayContextKind queueKind}))> setup(WidgetTester tester) async {
      final h = await Harness.create(tester, tracks: 12);
      final t = await _tracks(tester, h);
      Track at(int i, int lastPlayedAt) => t[i].copyWith(lastPlayedAt: Value(lastPlayedAt));
      final albums = [_album('artist|album 1', 'Album 1', lastPlayedAt: 100)];
      final playlistEntry = const PlaylistEntry(PlaylistSummary(Playlist(id: 1, name: 'Mix', createdAt: 0, uuid: 'u1', updatedAt: 0), 3));
      String describe(ResumeItem i) => switch (i.area) {
        ResumeArea.track || ResumeArea.podcast => '${i.area.name}:${i.track!.title}${i.queueIndex == null ? '' : ':queue'}',
        ResumeArea.album || ResumeArea.playlist => '${i.area.name}:${i.entry!.title}',
        ResumeArea.radio => 'radio:${i.radio!.name}',
        ResumeArea.daylist => 'daylist${i.queueIndex == null ? '' : ':queue'}',
      };
      List<String> run({bool daylist = true, PlayContextKind queueKind = PlayContextKind.library}) => [
        for (final i in recentResumeItems(
          current: t[0],
          queue: [t[0], t[1], t[2]],
          queueKind: queueKind,
          plays: [
            // The playing track is played last, yet the queue item stays the one shown.
            (kind: PlayContextKind.library, track: t[0], at: 950, name: null, uuid: null),
            (kind: PlayContextKind.album, track: t[1], at: 900, name: 'Album 1', uuid: null),
            (kind: PlayContextKind.playlist, track: t[1], at: 800, name: 'Mix', uuid: 'u1'),
            (kind: PlayContextKind.daylist, track: t[5], at: 700, name: null, uuid: null),
            (kind: PlayContextKind.library, track: t[2], at: 600, name: null, uuid: null),
            // A radio play is left out: the station comes from `radios`.
            (kind: PlayContextKind.radio, track: t[6], at: 999, name: 'Radio X', uuid: null),
          ],
          resumable: [for (var i = 3; i < 10; i++) at(i, 500 - 10 * i)],
          // The same album again, older: one item only.
          entries: [...albums, playlistEntry],
          radios: [_radio('Radio X', 300), _radio('Radio Y', 200)],
          daylist: daylist,
        ))
          describe(i),
      ];
      return (h, run);
    }

    testWidgets('limit 8, the queue first, the daylist once', (tester) async {
      final (h, run) = await setup(tester);
      expect(run(), [
        'track:Song 0:queue',
        'album:Album 1',
        'playlist:Mix',
        'daylist',
        'track:Song 2',
        'track:Song 3',
        'track:Song 4',
        'track:Song 5',
      ]);
      await h.dispose(tester);
    });

    testWidgets('with the Daylist card on Home no daylist item is listed', (tester) async {
      final (h, run) = await setup(tester);
      expect(run(daylist: false), [
        'track:Song 0:queue',
        'album:Album 1',
        'playlist:Mix',
        'track:Song 2',
        'track:Song 3',
        'track:Song 4',
        'track:Song 5',
        'track:Song 6',
      ]);
      await h.dispose(tester);
    });

    testWidgets('a playing daylist is the queue item and is not repeated', (tester) async {
      final (h, run) = await setup(tester);
      final out = run(queueKind: PlayContextKind.daylist);
      expect(out.first, 'daylist:queue');
      expect(out.where((s) => s.startsWith('daylist')), hasLength(1));
      expect(out, hasLength(8));
      await h.dispose(tester);
    });
  });
}
