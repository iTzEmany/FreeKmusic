// ignore_for_file: invalid_use_of_visible_for_testing_member, use_build_context_synchronously
// Temporary: "before" shots for the album/Daylist/import/devices visual refactor.
// Run: flutter test test_shots/scope_shots_test.dart --update-goldens
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/import_repository.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/sync/playlist_sync.dart';
import 'package:codecore/data/backup/user_data.dart';
import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/providers/daylist_providers.dart';
import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/jam_remote_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/data/repositories/library_check_repository.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart' show TrustedDevicesNotifier, trustedDevicesProvider;
import 'package:codecore/providers/tag_backup_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/services/import/exportify_zip.dart';
import 'package:codecore/services/import/import_diff.dart';
import 'package:codecore/services/import/imported_playlist.dart';
import 'package:codecore/services/import/playlist_import_service.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/jam/remote/jam_bridge.dart' show JamBridgeStatus;
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/services/tags/tag_backups.dart';
import 'package:codecore/ui/screens/cleanup/hidden_tracks_screen.dart';
import 'package:codecore/ui/screens/cleanup/tag_backups_screen.dart';
import 'package:codecore/ui/screens/daylist/daylist_screen.dart';
import 'package:codecore/ui/screens/devices/devices_sheet.dart';
import 'package:codecore/ui/screens/import/exportify_sync_screen.dart';
import 'package:codecore/ui/screens/import/import_detail_screen.dart';
import 'package:codecore/ui/screens/import/import_intro_page.dart';
import 'package:codecore/ui/screens/import/import_plan_screen.dart';
import 'package:codecore/ui/screens/import/import_review_screen.dart';
import 'package:codecore/ui/screens/jam/jam_outputs_sheet.dart';
import 'package:codecore/ui/screens/jam/jam_remote_sheets.dart';
import 'package:codecore/ui/screens/jam/jam_screen.dart';
import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:codecore/ui/screens/library/artist_screen.dart';
import 'package:codecore/ui/screens/library/favorites_screen.dart';
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import 'package:codecore/ui/screens/library/library_check_screen.dart';
import 'package:codecore/ui/screens/online/artist_page_screen.dart';
import 'package:codecore/ui/screens/online/online_album_screen.dart';
import 'package:codecore/ui/screens/settings/settings_pages.dart';
import 'package:codecore/ui/screens/share/share_screen.dart';
import 'package:codecore/ui/screens/share/sync_preview_dialog.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/l10n/l10n_ext.dart';
import 'package:codecore/ui/widgets/cc_app_bar.dart';
import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:codecore/ui/widgets/track_actions.dart' show TrackMenuHost;
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/fake_ytm.dart';
import 'support/seed.dart';
import 'support/shot_harness.dart';

// ---- network pictures: coloured covers served from memory ----

final _pictures = <Uint8List>[];

class _Http implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _Req(_pictures[url.toString().hashCode.abs() % _pictures.length]);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Req implements HttpClientRequest {
  _Req(this.bytes);
  final Uint8List bytes;
  @override
  final HttpHeaders headers = _Headers();
  @override
  Future<HttpClientResponse> close() async => _Res(bytes);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Headers implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Res extends Stream<List<int>> implements HttpClientResponse {
  _Res(this.bytes);
  final Uint8List bytes;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream<List<int>>.value(bytes).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

// ---- helpers ----

Future<void> _wait(Shot s) async {
  for (var i = 0; i < 3; i++) {
    await s.tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await s.settle();
  }
}

ProviderContainer _container(Shot s) => ProviderScope.containerOf(s.tester.element(find.byType(AppShell)));

/// The real shell (bottom bar / sidebar), library tab.
Future<NavigatorState> _shell(Shot s, List<Override> extra, {bool light = false, NavTab tab = NavTab.library}) async {
  await s.show(const TrackMenuHost(child: AppShell()),
      extra: extra, theme: light ? AppThemeId.chiaro : AppThemeId.notte);
  _container(s).read(navIndexProvider.notifier).set(tab.index);
  await s.settle();
  return _container(s).read(tabNavigatorKeysProvider)[tab.index].currentState!;
}

Future<void> _page(Shot s, Widget page, {List<Override> extra = const [], bool light = false}) async {
  final nav = await _shell(s, extra, light: light);
  unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => page)));
  await _wait(s);
}

Future<void> _sheet(Shot s, void Function(BuildContext) open, {List<Override> extra = const [], bool light = false}) async {
  final nav = await _shell(s, extra, light: light, tab: NavTab.home);
  open(nav.context);
  await _wait(s);
}

Future<void> _scroll(Shot s, double dy) async {
  // the page's own vertical scrollable is the last big one
  final f = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
  final state = s.tester.stateList<ScrollableState>(f).last;
  state.position.jumpTo(dy < 0 ? state.position.maxScrollExtent / 2 : dy);
  await _wait(s);
}

Future<T> _db<T>(Shot s, Future<T> Function() f) async => (await s.tester.runAsync(f)) as T;

// ---- fakes (borrowed from test/ui) ----

class _FakeDaylist extends DaylistNotifier {
  _FakeDaylist(this.value);
  final DaylistState value;
  @override
  Future<DaylistState?> build() async => value;
}

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState(active: true, peers: [
        Peer(id: 'a', name: 'Pc di Anna', host: '10.0.0.2', port: 1, platform: 'linux'),
      ]);
  @override
  Future<void> enter() async {}
  @override
  Future<void> leave() async {}
}

class _Trusted extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
        const TrustedDevice(id: 'a', name: 'Pc di Anna', fingerprint: 'a1f309bc77d24e10', pairedAt: 1700000000000, mine: true),
        const TrustedDevice(id: 'b', name: 'Tablet di casa', fingerprint: 'b2f309bc77d24e10', pairedAt: 1700086400000),
      ]);
}

class _Continue extends ContinueController {
  @override
  ContinueState build() => const ContinueState(peers: [
        ContinuePeer(
          peer: Peer(id: 'a', name: 'Pc di Anna', host: '10.0.0.2', port: 1, platform: 'linux'),
          capable: true,
          reachable: true,
          nowPlaying: ContinueNowPlaying(title: 'Instant Crush', artist: 'Daft Punk', playing: true),
        ),
        ContinuePeer(
          peer: Peer(id: 'b', name: 'Tablet di casa', host: '10.0.0.3', port: 1, platform: 'android'),
          capable: true,
          reachable: false,
          nowPlaying: null,
        ),
      ], listeningOnId: null, listeningOnName: null, busy: false);
  @override
  Future<void> refresh({bool poll = false}) async {}
}

class _Jam extends JamController {
  @override
  JamUiState build() => const JamUiState(
        phase: JamPhase.active,
        role: JamRole.host,
        peerName: 'Telefono di Anna',
        peerId: 'peer',
        jam: JamState(
          version: 3,
          items: [
            JamItem(id: 1, ownerDeviceId: 'host', title: 'Futura', ext: 'mp3', artist: 'Lucio Dalla', durationMs: 180000),
            JamItem(id: 2, ownerDeviceId: 'peer', title: 'Get Lucky', ext: 'mp3', artist: 'Daft Punk', durationMs: 248000),
            JamItem(id: 3, ownerDeviceId: 'p2', title: 'Sinnerman', ext: 'mp3', artist: 'Nina Simone', durationMs: 622000),
            JamItem(id: 4, ownerDeviceId: 'host', title: 'Comfortably Numb', ext: 'mp3', artist: 'Pink Floyd', durationMs: 382000),
          ],
          participants: [
            JamParticipant(id: 'peer', name: 'Telefono di Anna'),
            JamParticipant(id: 'p2', name: 'Tablet di Marco'),
          ],
          currentIndex: 0,
          playing: true,
          hostDeviceId: 'host',
          outputDeviceId: 'host',
          outputDeviceIds: ['host', 'peer'],
        ),
      );
  @override
  bool get queueFull => false;
  @override
  Future<void> invite() async {}
  @override
  Future<void> stopInviting() async {}
}

class _NoJam extends JamController {
  @override
  JamUiState build() => const JamUiState();
}

class _Bridge extends JamBridgeNotifier {
  @override
  JamBridgeState build() => const JamBridgeState(on: true, status: JamBridgeStatus.up);
  @override
  String? currentQr() => 'CCJ1:test-invito-jam-di-esempio';
  @override
  String? get code => 'ABCD-EFGH';
  @override
  DateTime? get codeExpiresAt => DateTime.now().add(const Duration(seconds: 25));
  @override
  Future<void> startCode() async {}
  @override
  void stopCode() {}
}

class _Import implements PlaylistImportService {
  @override
  Future<void> recoverAfterRestart() async {}
  @override
  Future<ImportDiff> previewSync(ImportedPlaylist csv, int playlistId) async => ImportDiff(
      added: csv.name == 'In macchina'
          ? const [
              ImportRow(index: 0, title: 'Azzurro', artists: ['Adriano Celentano']),
              ImportRow(index: 1, title: 'Caruso', artists: ['Lucio Dalla']),
            ]
          : const []);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

// ---- data ----

final _online = YtmAlbum(
  browseId: 'MPREb_wall',
  title: 'The Wall',
  artist: const YtmArtistRef(id: 'UCpf', name: 'Pink Floyd'),
  year: '1979',
  kindLabel: 'Album',
  coverUrl: 'https://x/wall',
  tracks: [
    for (final (i, t) in const [
      'In the Flesh?', 'The Thin Ice', 'Another Brick in the Wall, Pt. 1', 'The Happiest Days of Our Lives',
      'Another Brick in the Wall, Pt. 2', 'Mother', 'Goodbye Blue Sky', 'Empty Spaces', 'Young Lust',
      'One of My Turns', "Don't Leave Me Now", 'Comfortably Numb',
    ].indexed)
      YtmAlbumTrack(i + 1, ytmSong('w$i', t, seconds: 150 + i * 13)),
  ],
);

const _ref = YtmArtistRef(id: 'UCdp', name: 'Daft Punk', audience: '25,9 Mln ascoltatori mensili');

final _artistPage = YtmArtistPage(
  ref: _ref,
  description: 'Duo francese di musica elettronica formato a Parigi nel 1993 da Guy-Manuel de Homem-Christo e Thomas Bangalter. ' * 3,
  shelves: [
    YtmSongShelf('Brani più ascoltati', [
      for (final (i, t) in const ['One More Time', 'Get Lucky', 'Instant Crush', 'Digital Love', 'Veridis Quo'].indexed)
        YtResult(id: 'd$i', title: t, channel: 'Daft Punk', artists: const ['Daft Punk'], artistIds: const ['UCdp'],
            duration: Duration(seconds: 210 + i * 11), thumbnailUrl: 'https://x/song$i'),
    ], allSongs: const YtmBrowseLink('VLOLAK', null)),
    YtmReleaseShelf('Album', [
      for (final (i, t) in const ['Random Access Memories', 'Human After All', 'Discovery', 'Homework', 'Alive 2007', 'TRON: Legacy'].indexed)
        YtmRelease(browseId: 'MPREb_$i', title: t, subtitle: '${2013 - i * 3}', thumbnailUrl: 'https://x/al$i'),
    ], more: const YtmBrowseLink('MPAD', 'p')),
    YtmReleaseShelf('Singoli ed EP', [
      for (final (i, t) in const ['Lose Yourself to Dance', 'Doin’ It Right', 'Derezzed'].indexed)
        YtmRelease(browseId: 'MPREb_s$i', title: t, subtitle: 'Singolo • ${2014 - i}', thumbnailUrl: 'https://x/si$i'),
    ]),
    YtmArtistShelf('Ai fan potrebbe anche piacere', [
      for (final (i, n) in const ['Justice', 'Kavinsky', 'Air', 'Cassius'].indexed)
        YtmArtistRef(id: 'UCx$i', name: n),
    ]),
  ],
);

const _titles = ['Canzone di notte', 'Estate 1998', 'Mare dentro', 'Luce del mattino', 'Ritorno a casa', 'Vento d’autunno'];
const _bands = ['Negramaro', 'Subsonica', 'Elisa', 'Samuele Bersani', 'Afterhours', 'Carmen Consoli'];

List<ImportRow> _rows(int n) => [
      for (var i = 0; i < n; i++)
        ImportRow(
            index: i,
            title: '${_titles[i % 6]}${i >= 6 ? ' (parte 2)' : ''}',
            artists: [_bands[i % 6]],
            durationMs: 180000 + i * 4000),
    ];

String _cands(int i) =>
    '[{"id":"a$i","title":"${_titles[i % 6]}","channel":"${_bands[i % 6]} - Topic","durationSec":${180 + i * 4},"score":0.95},'
    '{"id":"b$i","title":"${_titles[i % 6]} (Live)","channel":"${_bands[i % 6]}","durationSec":${233 + i * 4},"score":0.6}]';

/// kind: 0 plan, 1 review, 2 detail.
Future<int> _seedImport(Shot s, int kind) => _db(s, () async {
      final pid = await PlaylistRepository(s.h.db).create('Indie italiano');
      final repo = ImportRepository(s.h.db);
      final id = await repo.create(playlistId: pid, sourceName: 'Indie italiano', rows: _rows(9));
      for (var i = 0; i < 9; i++) {
        final st = switch (kind) {
          0 => ImportItemStatus.planned,
          1 => i < 4 ? ImportItemStatus.downloaded : (i < 7 ? ImportItemStatus.review : ImportItemStatus.notFound),
          _ => i < 4 ? ImportItemStatus.downloaded : (i == 4 ? ImportItemStatus.notFound : ImportItemStatus.queued),
        };
        await repo.setItem(id, i, status: st, videoId: Value('a$i'), candidates: Value(_cands(i)), score: const Value(0.95));
      }
      await repo.setStatus(id, kind == 2 ? ImportStatus.running : ImportStatus.paused);
      return id;
    });

DaylistState _daylist(List<Track> t) => DaylistState(
      result: DaylistResult(
        slotIndex: 5,
        items: [for (final x in t) DaylistItem.own(x)],
        genres: const ['lo-fi', 'jazz', 'soul'],
        tooFew: false,
      ),
      slot: DaylistConfig.defaults().slots[5],
      slotIndex: 5,
      nextChange: DateTime(2026, 12, 29),
    );

Future<Override> _daylistOverride(Shot s) async {
  final all = await _db(s, () => s.h.db.select(s.h.db.tracks).get());
  return daylistProvider.overrideWith(() => _FakeDaylist(_daylist([for (var i = 0; i < 24; i += 2) all[i]])));
}

typedef _Body = Future<void> Function(Shot s);

final _ytdlp = ytDlpStatusProvider.overrideWith((ref) async => YtDlpStatus('2026.12.01'));

final Map<String, (_Body, bool)> _shots = {
  'album_local': ((s) async {
    final key = await _db(s, () async {
      final first = (await (s.h.db.select(s.h.db.tracks)..where((t) => t.album.equals('Random Access Memories'))).get()).first;
      for (final (i, t) in const ['The Game of Love', 'Giorgio by Moroder', 'Within', 'Touch', 'Beyond', 'Motherboard', 'Fragments of Time', 'Doin’ It Right', 'Contact'].indexed) {
        await s.h.db.into(s.h.db.tracks).insert(first.toCompanion(false).copyWith(
            id: const Value.absent(), path: Value('/m/ram/$i.mp3'), title: Value(t), trackNumber: Value(i + 5),
            durationMs: Value(200000 + i * 17000), isFavorite: Value(i == 1)));
      }
      return first.albumKey;
    });
    await _page(s, AlbumDetailScreen(album: AlbumSummary(albumKey: key, title: 'Random Access Memories', artist: 'Daft Punk',
        variousArtists: false, trackCount: 13, durationMs: 3300000, year: 2013, coverKey: s.seed.coverKeys[key])),
        light: _light);
  }, true),
  'album_online': ((s) => _page(s, const OnlineAlbumScreen(browseId: 'MPREb_wall'), extra: [
        onlineAlbumProvider.overrideWith((ref, id) async => CatalogResult(_online, DateTime(2026, 12, 20))),
      ]), false),
  'artist_local': ((s) async {
    await _shell(s, const []);
    final artists = await _db(s, () => _container(s).read(libraryQueriesProvider).watchArtists().first);
    final a = artists.firstWhere((a) => a.name == 'Daft Punk');
    unawaited(_container(s).read(tabNavigatorKeysProvider)[NavTab.library.index].currentState!
        .push(MaterialPageRoute<void>(builder: (_) => ArtistDetailScreen(artist: a))));
    await _wait(s);
  }, false),
  'artist_all_songs': ((s) async {
    await _db(s, () => s.h.db.customUpdate('UPDATE tracks SET play_count = id % 7'));
    await _shell(s, const []);
    final artists = await _db(s, () => _container(s).read(libraryQueriesProvider).watchArtists().first);
    final a = artists.firstWhere((a) => a.name == 'Daft Punk');
    unawaited(_container(s).read(tabNavigatorKeysProvider)[NavTab.library.index].currentState!
        .push(MaterialPageRoute<void>(builder: (_) => ArtistTracksScreen(artist: a))));
    await _wait(s);
  }, false),
  'playlist': ((s) async {
    final list = await _db(s, () async {
      final repo = PlaylistRepository(s.h.db);
      final id = await repo.create('Viaggio al mare');
      await repo.addTracks(id, [for (final t in (await s.h.db.select(s.h.db.tracks).get()).take(9)) t.id]);
      return (s.h.db.select(s.h.db.playlists)..where((p) => p.id.equals(id))).getSingle();
    });
    await _page(s, PlaylistDetailScreen(playlist: list));
  }, false),
  'favorites': ((s) async {
    await _db(s, () => s.h.db.customUpdate('UPDATE tracks SET is_favorite = 1 WHERE id IN (1, 4, 6, 9, 12, 15)'));
    await _page(s, const FavoritesScreen());
  }, false),
  'artist_online': ((s) => _page(s, const ArtistPageScreen(artist: _ref), extra: [
        artistPageProvider.overrideWith((ref, id) async => CatalogResult(_artistPage, DateTime(2026, 12, 20))),
      ]), false),
  'daylist': ((s) async => _page(s, const DaylistScreen(), extra: [
        await _daylistOverride(s),
        daylistClockProvider.overrideWithValue(() => DateTime(2026, 12, 28, 22)),
      ]), false),
  'daylist_card': ((s) async {
    await _shell(s, [await _daylistOverride(s)], tab: NavTab.home);
    await _wait(s);
    await s.tester.ensureVisible(find.byKey(const ValueKey('daylist-card')));
    await _wait(s);
  }, false),
  'daylist_settings': ((s) => _page(s, Builder(builder: (c) => Scaffold(
        appBar: CcAppBar(compactTitle: true, title: settingsPageTitle(c.l10n, SettingsPage.daylist)),
        body: const SettingsPageView(SettingsPage.daylist)))), false),
  'import_intro': ((s) => _page(s, ImportIntroPage(portalMissing: () async => false)), false),
  'import_plan': ((s) async => _page(s, ImportPlanScreen(importId: await _seedImport(s, 0))), false),
  'import_review': ((s) async => _page(s, ImportReviewScreen(importId: await _seedImport(s, 1))), false),
  'import_detail': ((s) async {
    final id = await _seedImport(s, 2);
    await _page(s, ImportDetailScreen(importId: id), extra: [
      importStepsProvider.overrideWith((ref) => Stream.value({(id, 6): ImportStepKind.searching})),
      importDownloadsProvider.overrideWithValue({
        (id, 5): DownloadItem(id: 1, result: const YtResult(id: 'a5', title: 'x', channel: 'x', duration: null),
            status: DownloadStatus.downloading, progress: 0.45, tag: importTag(id, 5)),
      }),
    ]);
  }, false),
  'exportify_sync': ((s) async {
    const names = ['In macchina', 'Notte', 'Allenamento', 'Domenica mattina'];
    await _page(s, ExportifySyncScreen(zip: ExportifyZipResult([
      for (final n in names) (fileName: '$n.csv', playlist: ImportedPlaylist(name: n, rows: _rows(6))),
    ], 1)), extra: [playlistImportServiceProvider.overrideWithValue(_Import())]);
  }, false),
  'library_check': ((s) async {
    await _db(s, () async {
      for (final title in ['Get Lucky', 'Futura', 'Sinnerman']) {
        final t = (await (s.h.db.select(s.h.db.tracks)..where((t) => t.title.equals(title))).get()).first;
        await s.h.db.into(s.h.db.tracks).insert(t.toCompanion(false).copyWith(
            id: const Value.absent(), path: Value('/m/Scaricati/$title.mp3'), bitrateKbps: const Value(128)));
      }
    });
    await _page(s, const LibraryCheckScreen(initialSection: LibraryCheckSection.duplicates));
    await _wait(s);
  }, false),
  'hidden_tracks': ((s) async {
    await _db(s, () => s.h.db.customUpdate('UPDATE tracks SET ignored = 1 WHERE id IN (2, 7, 11, 16, 24)'));
    await _page(s, const HiddenTracksScreen());
  }, false),
  'tag_backups': ((s) => _page(s, const TagBackupsScreen(), extra: [
        tagBackupsProvider.overrideWith((ref) async => [
              for (final (i, n) in const ['Dalla/01 Futura.mp3', 'The Wall/06 Mother.mp3', 'Discovery/01 One More Time.flac', 'Pastel Blues/03 Sinnerman.mp3'].indexed)
                TagBackup(id: '$i', path: '/home/utente/Musica/$n', createdAt: DateTime(2026, 12, 27 - i * 3, 18, 12), sizeBytes: 6400000 + i * 910000),
            ]),
      ]), false),
  'devices_sheet': ((s) => _sheet(s, (c) => DevicesSheet.show(c), light: _light, extra: [
        shareHubProvider.overrideWith(_Hub.new),
        trustedDevicesProvider.overrideWith(_Trusted.new),
        continueProvider.overrideWith(_Continue.new),
      ]), true),
  'share_screen': ((s) => _page(s, ShareScreen(openDevices: () {}), extra: [shareHubProvider.overrideWith(_Hub.new)]), false),
  'sync_preview': ((s) async {
    RemotePlaylist remote(String u, String n, int at, List<String> t) => RemotePlaylist(uuid: u, name: n, createdAt: 1,
        updatedAt: at, items: [for (final x in t) TrackRef(title: x, relPath: '$x.mp3')]);
    LocalPlaylist local(String u, String n, int at, List<int> ids) =>
        LocalPlaylist(id: 1, uuid: u, name: n, updatedAt: at, trackIds: ids);
    final plan = planSync(
      [local('u2', 'In macchina', 10, [1, 2]), local('u3', 'Notte', 90, [1])],
      [remote('u1', 'Viaggio al mare', 5, ['a', 'x']), remote('u2', 'In macchina', 20, ['c', 'a']), remote('u3', 'Notte', 50, ['b'])],
      (r) => const {'a': 1, 'b': 2, 'c': 3}[r.title],
    );
    await _sheet(s, (c) => showSyncPreview(c, plan, name: 'Pc di Anna', canAsk: true));
  }, false),
  'jam': ((s) => _page(s, const JamScreen(), extra: [jamProvider.overrideWith(_Jam.new), jamBridgeProvider.overrideWith(_Bridge.new), _ytdlp]), false),
  'jam_invite': ((s) => _sheet(s, JamInviteSheet.show,
      extra: [jamProvider.overrideWith(_Jam.new), jamBridgeProvider.overrideWith(_Bridge.new), _ytdlp]), false),
  'jam_join': ((s) => _sheet(s, (c) => JamJoinSheet.show(c), extra: [jamProvider.overrideWith(_NoJam.new), _ytdlp]), false),
  'jam_outputs': ((s) => _sheet(s, JamOutputsSheet.show, extra: [jamProvider.overrideWith(_Jam.new), _ytdlp]), false),
};

/// Set by the light variant of a shot.
var _light = false;

void main() {
  for (final size in [ShotSize.phone, ShotSize.desktop]) {
    for (final MapEntry(key: name, value: (body, hasLight)) in _shots.entries) {
      for (final light in [false, if (hasLight) true]) {
        final file = '$name${light ? '_light' : ''}';
        testWidgets('${size.name}_$file', (tester) => withShot(tester, size, (s) async {
              _light = light;
              final covers = <String, ui.Image>{};
              await s.tester.runAsync(() => s.h.store.writeSettings(s.h.store.readSettings()
                  .copyWith(autoEnrich: false, autoLyrics: false, autoCuriosities: false, creditsDetails: false)));
              await s.tester.runAsync(() async {
                if (_pictures.isEmpty) {
                  const colors = [Color(0xFFE0882B), Color(0xFF2FB5C9), Color(0xFFD94F5C), Color(0xFF45C27A), Color(0xFF7A3FD0), Color(0xFFC8A64B)];
                  for (final (i, c) in colors.indexed) {
                    await writeCover(s.coversDir, 'net$i', c);
                    _pictures.add(await File('${s.coversDir.path}/net$i.png').readAsBytes());
                  }
                }
                for (final f in s.coversDir.listSync().whereType<File>()) {
                  final codec = await ui.instantiateImageCodec(await f.readAsBytes());
                  covers[f.uri.pathSegments.last.split('.').first] = (await codec.getNextFrame()).image;
                }
              });
              coverImageStub = (key) => RawImage(image: covers[key], fit: BoxFit.cover);
              debugNetworkImageHttpClientProvider = _Http.new;
              try {
                await body(s);
                await s.expectShot(file);
                if (name == 'artist_online') {
                  await _scroll(s, -1);
                  await s.expectShot('${file}_scrolled');
                }
                if (name == 'share_screen') {
                  await _scroll(s, -1);
                  await s.expectShot('${file}_scrolled');
                }
              } finally {
                debugNetworkImageHttpClientProvider = null;
                coverImageStub = null;
              }
            }));
      }
    }
  }
}
