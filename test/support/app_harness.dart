import 'package:codecore/providers/artist_photo_providers.dart' show artistPhotoServiceProvider;
import 'package:codecore/providers/youtube_providers.dart' show downloadIndexProvider;
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/providers/romanization_providers.dart';
import 'package:codecore/services/lyrics/romanization_resolver.dart';
import 'package:codecore/providers/artist_merge_providers.dart';
import 'package:codecore/core/online/ytm_artist.dart' show YtmArtistRef;
import 'dart:io';
import 'package:codecore/providers/duplicate_providers.dart' show duplicateHasherProvider;
import 'package:codecore/providers/second_opinion_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show smartMixProvider;
import 'package:codecore/providers/player_streams.dart' show audioHandlerProvider;
import 'package:codecore/providers/radio_providers.dart' show radioAiredStoreProvider;
import 'package:codecore/services/radio/radio_aired.dart' show AiredSong, RadioAiredStore;

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_providers.dart' show systemDeviceNameProvider;
import 'package:codecore/providers/startup_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart' show albumMissingTracksProvider;
import 'package:codecore/core/online/ytm_artist.dart' show YtmAlbumTrack;
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/widgets/top_route.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:codecore/ui/widgets/track_actions.dart' show TrackMenuHost;

import 'fake_backend.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/ui/screens/settings/registry/settings_registry.dart';

/// Nothing aired and nothing kept: the real store reads the app support folder (no plugin in tests).
class _NoAired implements RadioAiredStore {
  @override
  Stream<List<AiredSong>> watch() => Stream.value(const []);
  @override
  Future<List<AiredSong>> all() async => const [];
  @override
  Future<void> clear() async {}
  @override
  Future<void> close() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class Harness {
  Harness._(this.db, this.handler, this.backend, this.store);

  final AppDatabase db;
  // Never loaded and never created (no tempDir here: its drain would wait on futures stuck in FakeAsync).
  final _downloadsFile = File('${Directory.systemTemp.path}/fkm_harness_none_${identityHashCode(Object())}/downloads.json');
  final CodecoreAudioHandler handler;
  final FakeBackend backend;
  final SettingsStore store;

  /// Overridable before `pump`: where cover files are looked up.
  Directory coversDir = Directory.systemTemp;

  static Future<Harness> create(WidgetTester tester, {int tracks = 0, bool radio = false, bool onlineOff = true, bool streamDefault = false, DateTime Function()? clock}) async {
    // D-563 turned the online helpers on by default; widget tests start with them off (no network, no timers).
    // Most widget tests were written for files on the device; the app default is stream (D-665), asked with [streamDefault].
    SharedPreferences.setMockInitialValues({
      if (!streamDefault) 'storageMode': 'device',
      if (onlineOff) ...{'autoEnrich': false, 'autoLyrics': false, 'autoCuriosities': false, 'creditsDetails': false},
    });
    final store = await SettingsStore.open();
    final db = AppDatabase(NativeDatabase.memory());
    final backend = FakeBackend();
    final handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
        onError: (_) {}, online: radio ? OnlineEntries() : null, clock: clock);
    for (var i = 0; i < tracks; i++) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
            path: '/m/t$i.mp3',
            title: 'Song $i',
            albumKey: 'artist|album ${i % 2}',
            format: 'mp3',
            sizeBytes: 1,
            mtimeMs: 1,
            addedAt: i,
            artist: const Value('Artist'),
            album: Value('Album ${i % 2}'),
            durationMs: const Value(185000),
          ));
    }
    return Harness._(db, handler, backend, store);
  }

  /// Id of the download folder (none by default); set before `pump`.
  int? downloadFolderId;

  /// What the lyrics view shows under the lines; set before `pump`.
  RomanizationState romanization = RomanizationState.off;

  /// What the artist-merge search answers (nothing by default); set before `pump`.
  Future<List<YtmArtistRef>>? Function(String) mergeSearch = (_) => Future.value(const <YtmArtistRef>[]);

  /// Lets `albumMissingTracksProvider` run for real (it needs a fake catalog); else it finds nothing.
  bool realAlbumMissing = false;

  List<Override> get overrides => [
        databaseProvider.overrideWithValue(db),
        audioHandlerProvider.overrideWithValue(handler),
        settingsStoreProvider.overrideWithValue(store),
        settingsEntriesProvider.overrideWithValue(settingsEntries),
        coversDirProvider.overrideWithValue(coversDir),
        // No two-second wait in widget tests.
        startupSettledProvider.overrideWith((ref) async {}),
        // Never a real search for the artist-merge suggestion.
        artistMergeSearchProvider.overrideWithValue(mergeSearch),
        // Never the real download folder (it would create ~/Music).
        downloadRootsProvider.overrideWithValue(const AsyncData(<String>[])),
        // No real online mix on a smart playlist page (it reads the app support folder); a test passes its own as an extra.
        smartMixProvider.overrideWith((ref, _) => const Stream.empty()),
        downloadFolderIdProvider.overrideWith((ref) async => downloadFolderId),
        // Not loaded (no file I/O on fake time); a test that needs its own passes it as an extra.
        downloadIndexProvider.overrideWith((ref) async => DownloadIndex(_downloadsFile)),
        // The real one reads the app support folder (no plugin in tests).
        romanizationProvider.overrideWith(
          (ref, id) => AsyncData(romanization),
        ),
        radioAiredStoreProvider.overrideWithValue(_NoAired()),
        // The hostname differs between machines and CI runners (golden phone_150 settings).
        systemDeviceNameProvider.overrideWithValue('Test PC'),
        // No photo downloads nor their state file.
        artistPhotoServiceProvider.overrideWithValue(null),
        // Never the real InnerTube catalog.
        // Opening «Controllo libreria» runs a second opinion and hashes same-size files: never online, never a real file.
        secondOpinionJobProvider.overrideWith(NoSecondOpinion.new),
        duplicateHasherProvider.overrideWithValue((p) async => p),
        if (!realAlbumMissing) albumMissingTracksProvider.overrideWith((ref, _) async => const <YtmAlbumTrack>[]),
      ];

  /// [overrides] with [extra] on top: a provider overridden in both keeps only the extra one
  /// (the same provider twice in a container is an assertion error).
  List<Override> overridesWith(List<Override> extra) {
    Object? originOf(Override o) => (o as dynamic).origin;
    final mine = {for (final e in extra) originOf(e)};
    return [...overrides.where((o) => !mine.contains(originOf(o))), ...extra];
  }

  Future<void> pump(WidgetTester tester, Widget child,
      {List<Override> extraOverrides = const [],
      Locale locale = const Locale('it'),
      double textScale = 1,
      CcColors colors = CcColors.notte}) async {
    await tester.pumpWidget(
        ProviderScope(
        overrides: overridesWith(extraOverrides),
        child: Consumer(builder: (_, ref, _) => MaterialApp(
          navigatorObservers: [ref.read(topRouteProvider)],
          theme: buildThemeFromColors(colors, false),
          locale: locale,
          builder: (c, w) => MediaQuery(
              data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(textScale)),
              child: w!),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TrackMenuHost(child: child),
        ))));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
    // Startup work (import recovery: a query, then a transaction) needs real time, then fake timers, or the db close never ends.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() async {
      await handler.dispose();
      await db.close();
    });
  }
}

/// The second opinion job that never goes online.
class NoSecondOpinion extends SecondOpinionNotifier {
  @override
  Future<void> run(List<int> ids, {bool force = false}) async {}
}
