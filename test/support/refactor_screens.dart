// The screens of the album/Daylist/import/devices refactor with data in them,
// for the accessibility (phone, PC, dark, light) and 200 % text tests (280.1).
import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/data/repositories/library_check_repository.dart';
import 'package:codecore/services/import/import_events.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/data/backup/user_data.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/import_repository.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/sync/playlist_sync.dart';
import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/providers/daylist_providers.dart';
import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart' show trustedDevicesProvider;
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/services/import/exportify_zip.dart';
import 'package:codecore/services/import/imported_playlist.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/services/online/catalog/ytm_radio_parser.dart' show RadioKind;
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/services/shuffle_plus/suggestion_pool.dart' show SuggestionCandidate;
import 'package:codecore/ui/screens/cleanup/hidden_tracks_screen.dart';
import 'package:codecore/ui/screens/daylist/daylist_screen.dart';
import 'package:codecore/ui/screens/devices/devices_sheet.dart';
import 'package:codecore/ui/screens/import/exportify_sync_screen.dart';
import 'package:codecore/ui/screens/import/import_detail_screen.dart';
import 'package:codecore/ui/screens/import/import_plan_screen.dart';
import 'package:codecore/ui/screens/import/import_review_screen.dart';
import 'package:codecore/ui/screens/jam/jam_outputs_sheet.dart';
import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:codecore/ui/screens/library/artist_screen.dart';
import 'package:codecore/ui/screens/library/library_check_screen.dart';
import 'package:codecore/ui/screens/online/artist_page_screen.dart';
import 'package:codecore/ui/screens/online/online_album_screen.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/screens/share/share_screen.dart';
import 'package:codecore/ui/screens/share/sync_preview_dialog.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'fake_ytm.dart';
import 'refactor_fakes.dart';
import 'wait_until.dart';

const _artist = ArtistSummary(key: 'artist', name: 'Artist', trackCount: 3, albumCount: 2);
const _album = AlbumSummary(
  albumKey: 'artist|album 0', title: 'Album 0', artist: 'Artist', variousArtists: false,
  trackCount: 2, durationMs: 370000, year: 2019, coverKey: null,
);
const _onlineArtist = YtmArtistRef(id: 'UCa', name: 'Artist', audience: '25,9 Mln ascoltatori mensili');

/// Every screen of the refactor, by name. The three of [refactorScreens276] are
/// already in the accessibility test for the dark theme.
const refactorScreens = [
  ...refactorScreens276,
  'album online',
  'artist all songs',
  'daylist',
  'daylist settings',
  'import running',
  'import review',
  'import plan',
  'spotify sync',
  'hidden tracks',
  'duplicates',
  'devices sheet',
  'devices sheet, jam on',
  'sync sheet',
  'manual link',
  'jam outputs',
];
const refactorScreens276 = ['album local', 'artist local', 'artist online'];

List<ImportRow> _rows(int n) => [
      for (var i = 0; i < n; i++)
        ImportRow(index: i, title: 'Brano $i', artists: const ['Negramaro'], durationMs: 185000),
    ];

/// kind: 0 plan, 1 review, 2 running.
Future<int> _import(Harness h, int kind) async {
  final pid = await PlaylistRepository(h.db).create('Indie italiano');
  final repo = ImportRepository(h.db);
  final id = await repo.create(playlistId: pid, sourceName: 'Indie italiano', rows: _rows(6));
  for (var i = 0; i < 6; i++) {
    final status = switch (kind) {
      0 => ImportItemStatus.planned,
      1 => i < 2 ? ImportItemStatus.downloaded : (i < 4 ? ImportItemStatus.review : ImportItemStatus.notFound),
      _ => i < 2 ? ImportItemStatus.downloaded : (i == 2 ? ImportItemStatus.notFound : ImportItemStatus.queued),
    };
    // Row 1 matches badly, so the plan has one to check.
    final seconds = i == 1 ? 233 : 185;
    await repo.setItem(id, i,
        status: status,
        videoId: Value('a$i'),
        candidates: Value('[{"id":"a$i","title":"Brano $i","channel":"Negramaro - Topic","durationSec":$seconds,"score":0.95},'
            '{"id":"b$i","title":"Brano $i (Live)","channel":"Negramaro","durationSec":240,"score":0.6}]'),
        score: const Value(0.95));
  }
  await repo.setStatus(id, kind == 2 ? ImportStatus.running : ImportStatus.paused);
  return id;
}

DaylistState _daylist(List<Track> tracks) => DaylistState(
      result: DaylistResult(
        slotIndex: 5,
        items: [
          for (final t in tracks) DaylistItem.own(t),
          DaylistItem.suggested(const SuggestionCandidate(
            YtResult(id: 'v1', title: 'Un brano suggerito', channel: 'Un canale', duration: Duration(seconds: 90)),
            's',
            RadioKind.song,
          )),
        ],
        genres: const ['lo-fi', 'jazz', 'soul'],
        tooFew: false,
      ),
      slot: DaylistConfig.defaults().slots[5],
      slotIndex: 5,
      nextChange: DateTime(2026, 12, 16),
    );

List<Override> get _devices => [
      shareHubProvider.overrideWith(() => FakeHub(more: true)),
      trustedDevicesProvider.overrideWith(() => FakeTrusted(more: true)),
      continueProvider.overrideWith(() => FakeContinue(more: true)),
    ];

SyncPlan _syncPlan() {
  RemotePlaylist remote(String u, String n, int at, List<String> t) => RemotePlaylist(
      uuid: u, name: n, createdAt: 1, updatedAt: at, items: [for (final x in t) TrackRef(title: x, relPath: '$x.mp3')]);
  LocalPlaylist local(String u, String n, int at, List<int> ids) =>
      LocalPlaylist(id: 1, uuid: u, name: n, updatedAt: at, trackIds: ids);
  return planSync(
    [local('u2', 'In macchina', 10, [1, 2]), local('u3', 'Notte', 90, [1])],
    [remote('u1', 'Viaggio al mare', 5, ['a', 'x']), remote('u2', 'In macchina', 20, ['c', 'a']), remote('u3', 'Notte', 50, ['b'])],
    (r) => const {'a': 1, 'b': 2, 'c': 3}[r.title],
  );
}

/// What only shows once the screen's data is there (for a sheet: only in the sheet).
Map<String, List<Finder>> _ready() => {
      'album local': [find.text('Song 0')],
      'album online': [find.text('In the Flesh?')],
      'artist local': [find.text('Song 0')],
      'artist online': [find.text('One More Time')],
      'artist all songs': [find.text('Song 0')],
      'daylist': [find.text('Song 0')],
      'daylist settings': [find.textContaining('Una playlist da 50 brani')],
      'import running': [find.textContaining('Brano 0')],
      'import review': [find.textContaining('Brano 2')],
      'import plan': [find.textContaining('Brano 0')],
      'spotify sync': [find.text('Domenica mattina')],
      'hidden tracks': [find.text('Song 0')],
      'duplicates': [find.textContaining('copia.mp3')],
      // Two providers: the hub and what each device is playing.
      'devices sheet': [find.textContaining('Instant Crush'), find.text('Pc di Anna')],
      'devices sheet, jam on': [find.textContaining('Tablet di Marco')],
      'sync sheet': [find.textContaining('Viaggio al mare')],
      'manual link': [find.text('Serve solo se i dispositivi non si trovano da soli')],
      'jam outputs': [find.textContaining('Tablet di Marco')],
    };

/// Pumps one screen of [refactorScreens] and waits for its data. [h] has 3 tracks.
Future<void> pumpRefactorScreen(
  WidgetTester tester,
  Harness h,
  String name, {
  double textScale = 1,
  CcColors colors = CcColors.notte,
}) async {
  Future<T> db<T>(Future<T> Function() f) async => (await tester.runAsync(f)) as T;
  late final Widget page;
  var extra = <Override>[];
  void Function(BuildContext)? sheet;
  switch (name) {
    case 'album local':
      page = const AlbumDetailScreen(album: _album);
    case 'album online':
      page = const OnlineAlbumScreen(browseId: 'MPREb_1');
      extra = [
        onlineAlbumProvider.overrideWith((ref, id) async => CatalogResult(
              YtmAlbum(browseId: 'MPREb_1', title: 'The Wall', artist: const YtmArtistRef(id: 'UCp', name: 'Pink Floyd'), year: '1979', kindLabel: 'Album', tracks: [
                YtmAlbumTrack(1, ytmSong('w1', 'In the Flesh?', seconds: 199)),
                YtmAlbumTrack(2, ytmSong('w2', 'Another Brick in the Wall, Pt. 1', seconds: 190)),
              ]),
              DateTime(2026, 1, 1),
            )),
      ];
    case 'artist local':
      page = const ArtistDetailScreen(artist: _artist);
    case 'artist online':
      page = const ArtistPageScreen(artist: _onlineArtist);
      extra = [
        artistPageProvider.overrideWith((ref, id) async => CatalogResult(
              YtmArtistPage(ref: _onlineArtist, description: 'Un duo francese di musica elettronica. ' * 8, shelves: [
                YtmSongShelf('Brani più ascoltati', [ytmSong('o1', 'One More Time', artist: 'Artist')],
                    allSongs: const YtmBrowseLink('VL1', null)),
                const YtmReleaseShelf('Album', [YtmRelease(browseId: 'MPREb_2', title: 'Discovery', subtitle: '2001')],
                    more: YtmBrowseLink('MPAD', 'p')),
                const YtmArtistShelf('Ai fan potrebbe anche piacere', [YtmArtistRef(id: 'UC2', name: 'Justice')]),
              ]),
              DateTime(2026, 1, 1),
            )),
      ];
    case 'artist all songs':
      page = const ArtistTracksScreen(artist: _artist);
    case 'daylist':
      final tracks = await db(() => h.db.select(h.db.tracks).get());
      page = const DaylistScreen();
      extra = [
        daylistProvider.overrideWith(() => FakeDaylist(_daylist(tracks))),
        daylistClockProvider.overrideWithValue(() => DateTime(2026, 12, 15, 23)),
      ];
    case 'daylist settings':
      page = const Scaffold(body: SettingsScreen(initial: SettingsPage.daylist));
    case 'import running':
      final id = await db(() => _import(h, 2));
      page = ImportDetailScreen(importId: id);
      extra = [
        importStepsProvider.overrideWith((ref) => Stream.value({(id, 4): ImportStepKind.searching})),
        importDownloadsProvider.overrideWithValue({
          (id, 3): DownloadItem(
              id: 1,
              result: const YtResult(id: 'a3', title: 'x', channel: 'x', duration: null),
              status: DownloadStatus.downloading,
              progress: 0.45,
              tag: importTag(id, 3)),
        }),
      ];
    case 'import review':
      final id = await db(() => _import(h, 1));
      page = ImportReviewScreen(importId: id);
    case 'import plan':
      final id = await db(() => _import(h, 0));
      page = ImportPlanScreen(importId: id, reviewPage: (_) => const SizedBox());
    case 'spotify sync':
      await db(() => PlaylistRepository(h.db).create('In macchina'));
      page = ExportifySyncScreen(
          zip: ExportifyZipResult([
        for (final n in const ['In macchina', 'Notte', 'Domenica mattina'])
          (fileName: '$n.csv', playlist: ImportedPlaylist(name: n, rows: _rows(3))),
      ], 1));
      extra = [playlistImportServiceProvider.overrideWithValue(FakeImport())];
    case 'hidden tracks':
      await db(() => h.db.customUpdate('UPDATE tracks SET ignored = 1'));
      page = const HiddenTracksScreen();
    case 'duplicates':
      await db(() async {
        final first = (await h.db.select(h.db.tracks).get()).first;
        await h.db.into(h.db.tracks).insert(first.toCompanion(false).copyWith(
            id: const Value.absent(), path: const Value('/m/Scaricati/copia.mp3'), bitrateKbps: const Value(128)));
      });
      page = const LibraryCheckScreen(initialSection: LibraryCheckSection.duplicates);
    case 'devices sheet':
      page = const Scaffold();
      extra = _devices;
      sheet = (c) => DevicesSheet.show(c);
    case 'devices sheet, jam on':
      page = const Scaffold();
      extra = [..._devices, jamProvider.overrideWith(FakeJam.new)];
      sheet = (c) => DevicesSheet.show(c);
    case 'sync sheet':
      page = const Scaffold();
      sheet = (c) => showSyncPreview(c, _syncPlan(), name: 'Pc di Anna', canAsk: true);
    case 'manual link':
      page = ShareScreen(openDevices: () {});
      extra = [shareHubProvider.overrideWith(FakeHub.new)];
    case 'jam outputs':
      page = const Scaffold();
      extra = [
        jamProvider.overrideWith(FakeJam.new),
        ytDlpStatusProvider.overrideWith((ref) async => YtDlpStatus('2026.12.01')),
      ];
      sheet = JamOutputsSheet.show;
    default:
      throw ArgumentError(name);
  }
  await h.pump(tester, page, extraOverrides: extra, textScale: textScale, colors: colors);
  if (sheet != null) sheet(tester.element(find.byType(Scaffold).first));
  for (final wanted in _ready()[name]!) {
    await pumpUntil(tester, () => wanted.evaluate().isNotEmpty,
        reason: '$name: no $wanted', step: const Duration(milliseconds: 100));
  }
  // End the sheet and page animations.
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}
