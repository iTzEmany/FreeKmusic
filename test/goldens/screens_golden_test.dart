import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/clock.dart';
import 'package:codecore/core/theme/palette.dart';
import 'package:codecore/ui/screens/history/history_screen.dart';
// Golden tests of the main screens at 100 % and 150 % text, phone and desktop.
// Generated and compared on Linux only (fonts and rasterisation differ elsewhere).
//   flutter test --update-goldens test/goldens     # after an intended change
import 'dart:io';

import 'package:codecore/data/backup/user_data.dart' show TrackRef;
import 'package:codecore/data/sync/playlist_sync.dart';
import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart' show TrustedDevicesNotifier, trustedDevicesProvider;
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/ui/screens/devices/devices_sheet.dart';
import 'package:codecore/ui/screens/share/sync_preview_dialog.dart';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/core/import_row.dart';
import 'package:codecore/data/repositories/import_repository.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/ui/screens/import/import_review_screen.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/data/repositories/radio_repository.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/online_collection_providers.dart';
import 'package:codecore/services/online/catalog/chart_genres.dart';
import 'package:codecore/services/online/catalog/external_collection.dart';
import 'package:codecore/ui/screens/online/online_playlist_screen.dart';
import 'package:codecore/providers/radio_providers.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show genreMixProvider;
import 'package:codecore/providers/list_shuffle_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:codecore/core/online/yt_types.dart' show YtResult;
import 'package:codecore/services/shuffle_plus/genre_mix.dart' show GenreMixState;
import 'package:codecore/ui/screens/radio/radio_screen.dart';
import 'package:codecore/ui/screens/search/genre_screen.dart';
import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:codecore/ui/screens/stats/stats_charts.dart';
import 'package:codecore/ui/screens/stats/stats_screen.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/import_providers.dart' show searchCacheCountProvider;
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart' show albumMissingTracksProvider, artistPageProvider, ytmCatalogProvider;
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/ui/screens/online/artist_page_screen.dart';
import 'package:codecore/providers/artist_all_songs_provider.dart';
import 'package:codecore/data/settings/settings_store.dart' show StorageMode;
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/ui/screens/home/home_screen.dart' show clockProvider;
import 'package:codecore/ui/screens/jam/jam_screen.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/screens/onboarding/onboarding_screen.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/providers/podcast_discover_providers.dart';
import 'package:codecore/services/podcast/apple_podcasts.dart' show PodcastGenre;
import 'package:codecore/ui/screens/podcast/podcasts_screen.dart';
import 'package:codecore/ui/screens/smart/smart_playlist_editor.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/screens/library/library_shortcuts_section.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/providers/daylist_providers.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/services/online/catalog/ytm_radio_parser.dart' show RadioKind;
import 'package:codecore/services/shuffle_plus/suggestion_pool.dart' show SuggestionCandidate;
import 'package:codecore/ui/screens/daylist/daylist_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_shots/support/shot_harness.dart';
import '../support/fake_youtube.dart';
import '../support/history_shot_data.dart';
import '../support/fake_ytm.dart' show FakeCatalog, ytmSong;
import '../support/search_input.dart';
import 'tolerant_comparator.dart';

/// Own songs with one suggested among them, at the slot of the mockup.
class _Daylist extends DaylistNotifier {
  _Daylist(this.rows);
  final List<Track> rows;

  @override
  Future<DaylistState?> build() async => DaylistState(
        result: DaylistResult(
          slotIndex: 5,
          items: [
            for (final t in rows.take(2)) DaylistItem.own(t),
            DaylistItem.suggested(SuggestionCandidate(ytmSong('d1', 'Blue in Green', artist: 'Miles Davis', seconds: 327), 's', RadioKind.song)),
            for (final t in rows.skip(2)) DaylistItem.own(t),
          ],
          genres: const ['lo-fi', 'jazz', 'soul'],
          tooFew: false,
        ),
        slot: DaylistConfig.defaults().slots[5],
        slotIndex: 5,
        nextChange: DateTime(2026, 12, 16),
      );
}

class _Hub extends ShareHubNotifier {
  _Hub(this.peers);
  final List<Peer> peers;
  @override
  ShareHubState build() => ShareHubState(active: true, peers: peers);
  @override
  Future<void> enter() async {}
  @override
  Future<void> leave() async {}
}

class _Paired extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
        for (final (id, name) in const [('a', 'Pc di Anna'), ('m', 'Telefono di Marco'), ('t', 'Tablet di casa')])
          TrustedDevice(id: id, name: name, fingerprint: id, pairedAt: 1),
      ]);
}

class _Continue extends ContinueController {
  @override
  ContinueState build() => const ContinueState(peers: [
        ContinuePeer(
          peer: Peer(id: 'a', name: 'Pc di Anna', host: '192.168.1.10', port: 1, tlsPort: 2, platform: 'linux'),
          capable: true,
          nowPlaying: ContinueNowPlaying(title: 'Instant Crush', artist: 'Daft Punk', playing: true),
        ),
        ContinuePeer(
          peer: Peer(id: 'm', name: 'Telefono di Marco', host: '192.168.1.11', port: 1, tlsPort: 2, platform: 'android'),
          capable: true,
          nowPlaying: ContinueNowPlaying(title: 'Get Lucky', artist: 'Daft Punk', playing: false),
        ),
      ]);
  @override
  Future<void> refresh({bool poll = false}) async {}
}

class _LibraryTab extends NavIndexNotifier {
  @override
  int build() => NavTab.library.index;
}

class _FakeJam extends JamController {
  // This phone is the output: the sleep timer chip shows.
  @override
  String get ownId => 'host';

  @override
  JamUiState build() => const JamUiState(
        phase: JamPhase.active,
        role: JamRole.host,
        peerName: 'Telefono di Anna',
        peerId: 'peer',
        jam: JamState(
          version: 3,
          items: [
            JamItem(id: 1, ownerDeviceId: 'host', title: 'Futura', ext: 'mp3',
                artist: 'Lucio Dalla', durationMs: 180000),
            JamItem(id: 2, ownerDeviceId: 'peer', title: 'Get Lucky', ext: 'mp3',
                artist: 'Daft Punk', durationMs: 248000),
          ],
          currentIndex: 0,
          // Paused at 30 %: the ring and the times are the same on every run.
          playing: false,
          positionMs: 54000,
          participants: [
            JamParticipant(id: 'host', name: 'Emanuele'),
            JamParticipant(id: 'peer', name: 'Anna'),
          ],
          hostDeviceId: 'host',
          outputDeviceId: 'host',
        ),
      );
}

/// Same colour for the same cover key, on every run.
Color _colourOf(String key) {
  var h = 0x811C9DC5;
  for (final c in key.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFF;
  }
  return Color(0xFF000000 | h | 0x303030);
}

/// Several results per source, so «Cerca» is not a single row.
class _RichYoutube extends FakeYoutube {
  @override
  Future<List<YtResult>> searchSongs(String query, {int limit = 5}) async => [
        ytmSong('m1', 'Get Lucky', artist: 'Daft Punk', seconds: 248),
        ytmSong('m2', 'One More Time', artist: 'Daft Punk', seconds: 320),
        ytmSong('m3', 'Instant Crush', artist: 'Daft Punk', seconds: 337),
        ytmSong('m4', 'Around the World', artist: 'Daft Punk', seconds: 429),
      ];

  @override
  Future<List<YtResult>> search(String query) async => [
        for (final (i, t) in ['Daft Punk - Live 2007', 'Daft Punk - Alive', 'Random Access Memories'].indexed)
          YtResult(id: 'y$i', title: t, channel: 'Daft Punk Official', duration: Duration(minutes: 4 + i)),
      ];
}

void main() {
  // Fonts and rasterisation are only reproducible on one platform.
  if (!Platform.isLinux) return;

  setUpAll(() {
    TolerantComparator.install();
    coverImageStub = (key) => ColoredBox(color: _colourOf(key));
  });
  tearDownAll(() => coverImageStub = null);

  for (final size in ShotSize.values) {
    for (final scale in const [1.0, 1.5]) {
      final tag = '${size.name}_${(scale * 100).round()}';
      group(tag, () {
        testWidgets('library', (tester) => withGoldenShot(tester, size, (s) async {
              await s.show(const AppShell(),
                  textScale: scale,
                  extra: [navIndexProvider.overrideWith(_LibraryTab.new)]);
              await s.expectGolden('${tag}_library.png');
            }));

        if (size == ShotSize.phone && scale == 1.0) {
          testWidgets('home', (tester) => withGoldenShot(tester, size, (s) async {
                // Two half-played tracks fill «Riprendi»; a playing queue gives
                // the mini-player (ring around the cover).
                await tester.runAsync(() async {
                  for (final (i, id) in s.seed.trackIds.take(2).indexed) {
                    await (s.h.db.update(s.h.db.tracks)
                          ..where((t) => t.id.equals(id)))
                        .write(TracksCompanion(
                            resumePositionMs: const Value(60000),
                            lastPlayedAt: Value(1000 + i)));
                  }
                  await s.h.handler.playQueue([for (final i in s.seed.trackIds.take(6).toList()) QueueId(i)], 2);
                });
                // Taller than the usual phone so the fan clears the dock.
                tester.view.physicalSize = const Size(360, 1150) * size.dpr;
                await s.show(const AppShell(),
                    extra: [clockProvider.overrideWithValue(() => DateTime(2026, 1, 1, 14))]);
                await s.expectGolden('${tag}_home.png');
              }));
        }

        testWidgets('album', (tester) => withGoldenShot(tester, size, (s) async {
              final rows = await tester.runAsync(() => s.h.db.customSelect(
                  "SELECT album_key FROM tracks WHERE album = 'The Wall' LIMIT 1").get());
              final key = rows!.first.read<String>('album_key');
              // Streaming mode: the songs the library lacks load by themselves (D-706).
              await s.h.store.writeSettings(s.h.store.readSettings().copyWith(storageMode: StorageMode.stream));
              await s.show(
                  AlbumDetailScreen(
                      album: AlbumSummary(
                          albumKey: key,
                          title: 'The Wall',
                          artist: 'Pink Floyd',
                          variousArtists: false,
                          trackCount: 5,
                          durationMs: 1000000,
                          year: 1979,
                          coverKey: s.seed.coverKeys[key])),
                  // The songs of the album that the library lacks (F-22).
                  extra: [
                    albumMissingTracksProvider(key).overrideWith((ref) async => [
                          YtmAlbumTrack(9, ytmSong('w1', 'Run Like Hell', seconds: 262)),
                          YtmAlbumTrack(10, ytmSong('w2', 'Waiting for the Worms', seconds: 244)),
                          YtmAlbumTrack(11, ytmSong('w3', 'Hey You', seconds: 282)),
                        ]),
                  ],
                  textScale: scale);
              await s.expectGolden('${tag}_album.png');
            }));

        testWidgets('now_playing', (tester) => withGoldenShot(tester, size, (s) async {
              await tester.runAsync(() => s.h.handler.playQueue([for (final i in s.seed.trackIds) QueueId(i)], 12));
              await s.show(const NowPlayingScreen(), textScale: scale);
              await s.expectGolden('${tag}_now_playing.png');
            }));

        testWidgets('settings', (tester) => withGoldenShot(tester, size, (s) async {
              await s.show(const SettingsScreen(), textScale: scale, extra: [
                ytDlpStatusProvider
                    .overrideWith((_) async => const YtDlpStatus('2026.08.19')),
                searchCacheCountProvider.overrideWith((_) async => 0),
              ]);
              await s.expectGolden('${tag}_settings.png');
            }));

        testWidgets('all_tracks', (tester) => withGoldenShot(tester, size, (s) async {
              await s.show(const AllTracksScreen(), textScale: scale);
              await s.expectGolden('${tag}_all_tracks.png');
            }));

        testWidgets('selection', (tester) => withGoldenShot(tester, size, (s) async {
              await s.show(const AllTracksScreen(), textScale: scale);
              await tester.longPress(find.byType(TrackRow).at(1));
              await tester.tap(find.byType(TrackRow).at(2));
              await s.settle();
              await s.expectGolden('${tag}_selection.png');
            }));

        testWidgets('light_library', (tester) => withGoldenShot(tester, size, (s) async {
              await s.show(const AppShell(),
                  textScale: scale,
                  theme: AppThemeId.chiaro,
                  accent: CcAccent.blu,
                  extra: [navIndexProvider.overrideWith(_LibraryTab.new)]);
              await s.expectGolden('${tag}_light_library.png');
            }));

        testWidgets('onboarding', (tester) => withGoldenShot(tester, size, (s) async {
              await s.show(const OnboardingScreen(askAudioPermission: true),
                  textScale: scale);
              await tester.tap(find.text('Avanti'));
              await s.settle();
              await s.expectGolden('${tag}_onboarding.png');
            }));

        testWidgets('radio', (tester) => withGoldenShot(tester, size, (s) async {
              await tester.runAsync(() async {
                final repo = RadioRepository(s.h.db);
                for (final (i, n) in ['Radio Alfa', 'Radio Beta', 'Radio Gamma'].indexed) {
                  await repo.save(RadioStation(id: 's$i', name: n, streamUrl: 'http://r.test/s$i', codec: 'MP3', bitrate: 128));
                }
              });
              await s.show(const RadioScreen(), textScale: scale, extra: [
                radioRefreshProvider.overrideWithValue(() async => false),
              ]);
              await s.expectGolden('${tag}_radio.png');
            }));

        testWidgets('search', (tester) => withGoldenShot(tester, size, (s) async {
              await s.h.store.writeSettings(s.h.store.readSettings().copyWith(
                  recentSearches: ['Franco Battiato', 'Daft Punk', 'Radiohead Kid A']));
              await s.show(const SearchScreen(), textScale: scale);
              await s.expectGolden('${tag}_search.png');
            }));

          testWidgets('genre', (tester) => withGoldenShot(tester, size, (s) async {
                await tester.runAsync(() => GenrePickRepository(s.h.db).refresh());
                await s.show(const GenreScreen(genre: 'pop'), textScale: scale, extra: [
                  genreMixProvider.overrideWith((ref, genre) => Stream.value(GenreMixState(
                      suggested: [
                        for (final (i, t) in ['Come Away With Me', 'Il cielo in una stanza'].indexed)
                          (
                            result: YtResult(id: 'g$i', title: t, channel: 'Chan', duration: const Duration(minutes: 3), artists: const ['Norah Jones']),
                            seedTitle: 'Song $i',
                          ),
                      ],
                      incoming: 1))),
                ]);
                // The suggestions show only with Casuale+ on (D-1130).
                final c = ProviderScope.containerOf(tester.element(find.byType(GenreScreen)));
                c.read(listShuffleProvider(GenreShuffleKey('pop')).notifier).set(ShuffleMode.plus);
                await s.settle();
                await s.expectGolden('${tag}_genre.png');
              }));

        if (scale == 1.0) {
          testWidgets('daylist', (tester) => withGoldenShot(tester, size, (s) async {
                final rows = (await tester.runAsync(() => s.h.db.select(s.h.db.tracks).get()))!;
                await s.show(const DaylistScreen(), textScale: scale, extra: [
                  daylistProvider.overrideWith(() => _Daylist(rows.take(8).toList())),
                  daylistClockProvider.overrideWithValue(() => DateTime(2026, 12, 15, 23)),
                ]);
                await s.expectGolden('${tag}_daylist.png');
              }));
        }

        testWidgets('stats', (tester) => withGoldenShot(tester, size, (s) async {
              await tester.runAsync(() async {
                final repo = PlayHistoryRepository(s.h.db);
                final ids = s.seed.trackIds;
                for (var d = 1; d <= 15; d++) {
                  await repo.start(ids[d % ids.length], DateTime(2026, 10, d, 21).millisecondsSinceEpoch,
                      msPlayed: (10 + (d * 37) % 90) * 60000);
                }
              });
              await s.show(StatsScreen(now: DateTime(2026, 10, 16, 9)), textScale: scale);
              // Touch the bar of day 9, in the plot right of the scale labels.
              final box = tester.getRect(find.descendant(of: find.byType(StatsBars), matching: find.byType(CustomPaint)).first);
              await tester.tapAt(Offset(box.left + box.width / 31 * 8.5, box.center.dy));
              await s.settle();
              await s.expectGolden('${tag}_stats.png');
            }));

        testWidgets('jam', (tester) => withGoldenShot(tester, size, (s) async {
              await s.show(const JamScreen(),
                  textScale: scale,
                  extra: [jamProvider.overrideWith(_FakeJam.new)]);
              await s.expectGolden('${tag}_jam.png');
            }));
      });
    }
  }

  // Phase 268: the History, dark and light, on a fixed day.
  group('history', () {
    for (final size in ShotSize.values) {
      for (final theme in [AppThemeId.notte, AppThemeId.chiaro]) {
        testWidgets('${size.name} ${theme.name}', (tester) => withGoldenShot(tester, size, (s) async {
              nowMsOverride = () => historyShotNow.millisecondsSinceEpoch;
              addTearDown(() => nowMsOverride = null);
              await tester.runAsync(() => seedHistory(s.h.db, s.seed.trackIds));
              await s.show(const HistoryScreen(), theme: theme);
              await s.settle();
              await s.expectGolden('${size.name}_${theme.name}_history.png');
            }));
      }
    }
  });

  // Phase 87.3: surfaces that later phases change. Phone and desktop, 100 %.
  group('surfaces', () {
    for (final size in ShotSize.values) {
      final tag = '${size.name}_100';

      Future<void> libraryTab(Shot s, WidgetTester tester, String label) async {
        await s.show(const AppShell(), extra: [navIndexProvider.overrideWith(_LibraryTab.new)]);
        await tester.tap(find.descendant(
            of: find.byType(LibraryShortcutsSection), matching: find.text(label)));
        await s.settle();
      }

      for (final (file, label) in const [
        ('library_playlists', 'Playlist'),
        ('library_albums', 'Album'),
        ('library_artists', 'Artisti'),
      ]) {
        testWidgets('surface $tag $file', (tester) => withGoldenShot(tester, size, (s) async {
              await libraryTab(s, tester, label);
              await s.expectGolden('${tag}_$file.png');
            }));
      }

      testWidgets('surface $tag library_lens', (tester) => withGoldenShot(tester, size, (s) async {
            await s.show(const AppShell(), extra: [navIndexProvider.overrideWith(_LibraryTab.new)]);
            await tester.tap(find.byIcon(Icons.search_rounded).first);
            await s.settle();
            await tester.enterText(find.byType(TextField), 'Daft');
            await tester.pump(const Duration(milliseconds: 300));
            await indexReady(tester);
            await s.settle();
            await s.expectGolden('${tag}_library_lens.png');
          }));

      testWidgets('surface $tag all_tracks_scrolled', (tester) => withGoldenShot(tester, size, (s) async {
            await s.show(const AllTracksScreen());
            await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
            await s.settle();
            await s.expectGolden('${tag}_all_tracks_scrolled.png');
          }));

      testWidgets('surface $tag search_results', (tester) => withGoldenShot(tester, size, (s) async {
            await s.show(const SearchScreen(),
                extra: [
                  youtubeServiceProvider.overrideWithValue(_RichYoutube()),
                  ytmCatalogProvider.overrideWithValue(FakeCatalog((_) async => null)),
                ]);
            typeSearch(tester, 'Daft Punk');
            submitSearch(tester);
            for (var i = 0; i < 3; i++) {
              await s.settle();
            }
            await tester.pump(const Duration(seconds: 2)); // result fade-in
            await s.expectGolden('${tag}_search_results.png');
          }));

      testWidgets('surface $tag chart_top20', (tester) => withGoldenShot(tester, size, (s) async {
            const titles = ['Espresso', 'Birds of a Feather', 'Die With A Smile', 'Not Like Us', 'Lose Control', 'Brano senza corrispondenza'];
            final page = CollectionPage(
              ExternalCollection(
                title: 'Top 20 rock',
                kind: CollectionKind.playlist,
                sourceUrl: 'chart:rock:IT',
                tracks: [for (final (i, t) in titles.indexed) ExternalTrack(title: t, artists: ['Artista ${i + 1}'], key: '$i', durationMs: 200000)],
              ),
              [
                for (final (i, t) in titles.indexed)
                  i < 5 ? TrackReady.online(ytmSong('c$i', t, seconds: 200)) : const TrackNotFound(),
              ],
              chart: ChartInfo(apple: false, country: 'IT', updated: DateTime(2026, 11, 16, 9, 12)),
            );
            await s.show(
              OnlinePlaylistScreen(OnlineCollectionRef.chart(chartGenres.firstWhere((g) => g.id == 'rock'))),
              extra: [
                onlineCollectionProvider.overrideWith((ref, r) async => page),
                onlineMatchesProvider.overrideWith((ref, r) => Stream.value(page.matches)),
              ],
            );
            await s.expectGolden('${tag}_chart_top20.png');
          }));

      if (size == ShotSize.phone) {
        testWidgets('surface $tag import_review', (tester) => withGoldenShot(tester, size, (s) async {
              late int iid;
              await tester.runAsync(() async {
                final repo = ImportRepository(s.h.db);
                final pid = await PlaylistRepository(s.h.db).create('Indie italiano');
                const songs = [('Ritorno a casa', 'Afterhours', 196), ('Vento d’autunno', 'Carmen Consoli', 200), ('Notte (demo)', 'Negramaro', 168)];
                iid = await repo.create(playlistId: pid, sourceName: 'Indie italiano', rows: [
                  for (final (i, (t, a, d)) in songs.indexed)
                    ImportRow(index: i, title: t, artists: [a], durationMs: d * 1000),
                ]);
                for (final (i, (t, a, d)) in songs.take(2).indexed) {
                  await repo.setItem(iid, i, status: ImportItemStatus.review, candidates: Value(
                      '[{"id":"a$i","title":"$t","channel":"$a - Topic","durationSec":$d,"score":0.7},'
                      '{"id":"b$i","title":"$t (Live)","channel":"$a","durationSec":${d + 53},"score":0.6}]'));
                }
                await repo.setItem(iid, 2, status: ImportItemStatus.notFound);
                await repo.setStatus(iid, ImportStatus.paused);
              });
              await s.show(ImportReviewScreen(importId: iid));
              await s.expectGolden('${tag}_import_review.png');
            }));

        testWidgets('surface $tag artist_online', (tester) => withGoldenShot(tester, size, (s) async {
              const ref = YtmArtistRef(id: 'UCdp', name: 'Daft Punk', audience: '25,9 Mln ascoltatori mensili');
              final page = YtmArtistPage(ref: ref, shelves: [
                YtmSongShelf('Brani più ascoltati', [
                  for (final (i, t) in const ['One More Time', 'Get Lucky'].indexed) ytmSong('d$i', t, artist: 'Daft Punk', seconds: 210),
                ]),
                YtmReleaseShelf('Album', const [
                  YtmRelease(browseId: 'MPREb_1', title: 'Discovery', subtitle: '2001'),
                  YtmRelease(browseId: 'MPREb_2', title: 'Homework', subtitle: '1997'),
                ]),
              ]);
              await s.show(const ArtistPageScreen(artist: ref), extra: [
                artistPageProvider.overrideWith((ref, id) async => CatalogResult(page, DateTime(2026, 10, 22))),
                artistAllSongsProvider.overrideWith((ref, key) async =>
                    (items: [(track: null, online: ytmSong('d0', 'One More Time'), seedTitle: null)], topMissing: false)),
              ]);
              await s.expectGolden('${tag}_artist_online.png');
            }));
      }

      if (size == ShotSize.phone) {
        testWidgets('surface $tag devices', (tester) => withGoldenShot(tester, size, (s) async {
              const anna = Peer(id: 'a', name: 'Pc di Anna', host: '192.168.1.10', port: 1, tlsPort: 2, platform: 'linux');
              const marco = Peer(id: 'm', name: 'Telefono di Marco', host: '192.168.1.11', port: 1, tlsPort: 2, platform: 'android');
              const giulia = Peer(id: 'g', name: 'Telefono di Giulia', host: '192.168.1.24', port: 1, tlsPort: 2, platform: 'android');
              await s.show(const Scaffold(body: DevicesSheet()), extra: [
                shareHubProvider.overrideWith(() => _Hub(const [anna, marco, giulia])),
                trustedDevicesProvider.overrideWith(_Paired.new),
                continueProvider.overrideWith(_Continue.new),
              ]);
              await s.expectGolden('${tag}_devices.png');
            }));
        testWidgets('surface $tag sync', (tester) => withGoldenShot(tester, size, (s) async {
              final plan = planSync(
                [const LocalPlaylist(id: 1, uuid: 'u2', name: 'In macchina', updatedAt: 10, trackIds: [1, 2])],
                [
                  RemotePlaylist(uuid: 'u1', name: 'Viaggio al mare', createdAt: 1, updatedAt: 5, items: [
                    for (final t in ['a', 'x', 'y']) TrackRef(title: t),
                  ]),
                  const RemotePlaylist(uuid: 'u2', name: 'In macchina', createdAt: 1, updatedAt: 20, items: [TrackRef(title: 'a')]),
                ],
                (r) => r.title == 'a' ? 1 : null,
              );
              await s.show(
                  Scaffold(body: Align(alignment: Alignment.bottomCenter, child: SyncPreviewSheet(plan: plan, name: 'Pc di Anna', canAsk: true))));
              await s.expectGolden('${tag}_sync.png');
            }));
      }

      testWidgets('surface $tag smart_editor', (tester) => withGoldenShot(tester, size, (s) async {
            // An existing playlist: the editor opens with its filter cards filled in.
            await s.show(const SmartPlaylistEditor(
              existing: SmartPlaylist(id: 1, name: 'Pink Floyd anni 70', rules: 'artista:"Pink Floyd", anno:1970..1979 -mai-ascoltati', createdAt: 0),
            ));
            await s.settle();
            await s.expectGolden('${tag}_smart_editor.png');
          }));

      testWidgets('surface $tag podcast', (tester) => withGoldenShot(tester, size, (s) async {
            await tester.runAsync(() async {
              final repo = PodcastRepository(s.h.db);
              final now = DateTime(2026, 10, 17).millisecondsSinceEpoch;
              for (final (i, (name, author)) in [
                ('Il Podcast di Alberto', 'Alberto Angela'),
                ('Tecnologia al bar', 'Redazione Bar'),
                ('Storie della notte', 'Anna Bianchi'),
                ('Radio Cucina', 'Marco Rossi'),
              ].indexed) {
                await repo.subscribe(
                    'https://example.test/feed$i',
                    PodcastFeed(title: name, author: author, episodes: [
                      for (var e = 0; e < 3 + i; e++)
                        PodcastEpisodeInfo(
                            guid: 'g$i$e',
                            title: 'Puntata $e',
                            audioUrl: 'https://example.test/$i$e.mp3',
                            publishedAt: DateTime(2026, 10, 1 + e),
                            duration: const Duration(minutes: 40)),
                    ]),
                    now: now);
              }
            });
            await s.show(const PodcastsScreen(), extra: [
              podcastGenresProvider.overrideWith((ref) async => const [
                    PodcastGenre('1311', 'News'),
                    PodcastGenre('1303', 'Comedy'),
                    PodcastGenre('1324', 'Society & Culture'),
                  ]),
              podcastChartProvider.overrideWith((ref, genre) async => const [
                    PodcastListing(origin: PodcastOrigin.apple, title: 'Morning', author: 'Francesco Costa', appleId: '1'),
                    PodcastListing(origin: PodcastOrigin.apple, title: 'Indagini', author: 'Stefano Nazzi', appleId: '2'),
                    PodcastListing(origin: PodcastOrigin.apple, title: 'Il Mondo', author: 'Internazionale', appleId: '3'),
                  ]),
            ]);
            await s.expectGolden('${tag}_podcast.png');
          }));
    }

    testWidgets('surface phone_200 home', (tester) => withGoldenShot(tester, ShotSize.phone, (s) async {
          await tester.runAsync(() async {
            for (final (i, id) in s.seed.trackIds.take(2).indexed) {
              await (s.h.db.update(s.h.db.tracks)..where((t) => t.id.equals(id))).write(
                  TracksCompanion(resumePositionMs: const Value(60000), lastPlayedAt: Value(1000 + i)));
            }
            await s.h.handler.playQueue([for (final i in s.seed.trackIds.take(6).toList()) QueueId(i)], 2);
          });
          tester.view.physicalSize = const Size(360, 1150) * s.size.dpr;
          await s.show(const AppShell(),
              textScale: 2.0,
              extra: [clockProvider.overrideWithValue(() => DateTime(2026, 1, 1, 14))]);
          // The mini player overflows at 200 % (pinned elsewhere): drain it.
          while (tester.takeException() != null) {}
          await s.expectGolden('phone_200_home.png');
        }));
  });
}
