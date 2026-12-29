import 'dart:async';

import 'package:drift/drift.dart' show Value;

import '../../core/app_log.dart';
import '../../core/online/yt_types.dart';
import '../../data/db/app_database.dart';
import '../../data/library/track_matcher.dart';
import '../../data/repositories/import_repository.dart';
import '../../data/repositories/playlist_repository.dart';
import '../online/search/query_cleaner.dart';
import '../online/ytdlp/download_queue.dart';
import '../online/ytdlp/youtube_service.dart';
import 'import_candidate.dart';
import 'import_chain.dart';
import 'import_diff.dart';
import 'import_downloads.dart';
import 'import_events.dart';
import 'import_flags_store.dart';
import 'import_matching.dart';
import 'import_options.dart';
import 'import_progress.dart';
import 'import_runner.dart';
import 'import_sync.dart';
import 'import_waits.dart';
import 'imported_playlist.dart';
export '../../data/repositories/hidden_playlists.dart' show ytmAlbumSourceKind;
export 'import_events.dart';

/// Turns the rows of a CSV into a playlist: links what the library already
/// has, searches the rest, downloads it and puts it at its place.
class PlaylistImportService {
  PlaylistImportService({
    required this.imports,
    required this.playlists,
    required this.loadLibrary,
    required this.youtube,
    required this.enqueue,
    required this.cancelDownloads,
    required this.settled,
    required this.trackIdForPath,
    required this.pathForVideo,
    required this.applyTags,
    required this.flags,
    this.forgetSearches,
    this.trackDurationMs,
    this.fetchCover,
    this.enrichLater,
    this.saveNow,
    this.thresholds,
    this.youtubeEnabled = true,
    this.searchGap = const Duration(milliseconds: 1500),
    this.pollDelay = const Duration(milliseconds: 400),
    this.maxInFlight = 3,
    this.networkBackoff = const [
      Duration(seconds: 30),
      Duration(minutes: 1),
      Duration(minutes: 2),
      Duration(minutes: 5),
      Duration(minutes: 10),
      Duration(minutes: 10),
    ],
    this.rateLimitBackoff = const [
      Duration(minutes: 15),
      Duration(minutes: 30),
      Duration(minutes: 60),
    ],
  }) {
    _waits = ImportWaits(networkBackoff: networkBackoff, rateLimitBackoff: rateLimitBackoff);
    downloads = ImportDownloads(
      imports: imports,
      playlists: playlists,
      flags: flags,
      enqueue: enqueue,
      trackIdForPath: trackIdForPath,
      pathForVideo: pathForVideo,
      applyTags: applyTags,
      setStep: _steps.set,
      onLinked: (id) => _etas.of(id).rowDone(linked: true),
      saveNow: saveNow,
      trackDurationMs: trackDurationMs,
      fetchCover: fetchCover,
      enrichLater: enrichLater,
    );
    matching = ImportMatching(
      imports: imports,
      youtube: youtube,
      loadLibrary: loadLibrary,
      thresholds: thresholds,
      searchGap: searchGap,
    );
    _runner = ImportRunner(
      imports: imports,
      matching: matching,
      downloads: downloads,
      waits: _waits,
      steps: _steps,
      etas: _etas,
      nextBlock: _nextBlock,
      settled: settled,
      emit: _emit,
      resume: resume,
      forgetSearches: forgetSearches,
      youtubeEnabled: youtubeEnabled,
      searchGap: searchGap,
      pollDelay: pollDelay,
      maxInFlight: maxInFlight,
    );
    _sync = ImportSyncReader(imports: imports, playlists: playlists);
  }

  final ImportRepository imports;
  final PlaylistRepository playlists;
  final Future<List<LibraryEntryLite>> Function() loadLibrary;
  final YoutubeService youtube;
  final void Function(YtResult result, String tag) enqueue;
  final void Function(bool Function(DownloadItem item) test) cancelDownloads;
  final Stream<DownloadItem> settled;
  final Future<int?> Function(String path) trackIdForPath;
  final Future<String?> Function(YtResult video) pathForVideo;
  final Future<void> Function(int trackId, ImportRow row) applyTags;
  final bool youtubeEnabled;

  /// Per-import device flags («scarica anche»).
  final ImportFlagsStore flags;

  /// Length of the downloaded file as read by the scanner; without it the
  /// «wrong length» check is skipped.
  final Future<int?> Function(int trackId)? trackDurationMs;

  /// Looks the album cover up after a download (only for imports that asked).
  final Future<void> Function(int trackId, ImportRow row)? fetchCover;

  /// Hands a saved song over to the background enrichment (lyrics, missing
  /// tags), once the CSV tags are on it.
  final void Function(int trackId)? enrichLater;

  /// Saves [YtResult] as a library row without a file and returns its id. With it, a song that cannot be
  /// saved is a failed item, never a download (unless «scarica anche»); without it every row downloads.
  final Future<int?> Function(YtResult r)? saveNow;

  /// Cut-offs read at each search, so a change in the settings applies at once.
  final MatchThresholds Function()? thresholds;

  /// Drops cached search answers; called when a chosen video proved unavailable.
  final void Function(List<String> queries)? forgetSearches;

  /// Pause between two YouTube searches (be gentle: 429 is the main risk).
  final Duration searchGap;
  final Duration pollDelay;

  /// Downloads of one import allowed to wait in the queue at the same time.
  final int maxInFlight;

  /// Waits before trying again after a network error or a rate limit, one
  /// after the other while the failures go on; past the last the import
  /// pauses (an import left alone at night must not stop at the first error).
  final List<Duration> networkBackoff, rateLimitBackoff;

  late final ImportMatching matching;
  late final ImportDownloads downloads;
  late final ImportWaits _waits;
  late final ImportRunner _runner;
  late final ImportSyncReader _sync;
  final _events = StreamController<ImportEvent>.broadcast();
  final _steps = ImportStepTracker();
  final _etas = ImportEtas();

  /// Import -> the block that starts when it finishes (lost on restart: the
  /// blocks are then paused, and resumed by hand like any paused import).
  final _nextBlock = <int, int>{};

  Stream<ImportEvent> get events => _events.stream;

  /// The rows being searched or enriched right now (a search and the tags of
  /// finished downloads go on at the same time).
  ImportSteps get currentSteps => _steps.current;
  Stream<ImportSteps> get steps => _steps.changes;

  /// What the engine waits for before it tries again (null = not waiting).
  ImportWait? get currentWait => _waits.current;
  Stream<ImportWait?> get waits => _waits.changes;

  /// Time left for [left] more rows of an import; null until it has a pace.
  Duration? etaFor(int importId, int left) => _etas.remaining(importId, left);

  void dispose() {
    _runner.dispose();
    _events.close();
    _steps.close();
    _waits.close();
  }

  /// Creates the playlist (or reuses [intoPlaylistId]) and starts the import.
  /// Rows already imported into that playlist are left out. With [blockSize]
  /// the rows are split in several imports run one after the other (row
  /// numbers are kept); returns the id of the first.
  Future<int> start(
    ImportedPlaylist csv, {
    String? name,
    int? intoPlaylistId,
    ImportOptions options = const ImportOptions(),
    int? blockSize,
  }) async {
    final label = (name?.trim().isNotEmpty ?? false) ? name!.trim() : csv.name;
    final playlistId = intoPlaylistId ?? await playlists.create(label);
    var rows = ImportSyncReader.withAbsoluteLocations(csv);
    if (intoPlaylistId != null) {
      rows = await _sync.withoutAlreadyImported(intoPlaylistId, rows);
    }
    final size = blockSize != null && blockSize > 0 ? blockSize : rows.length;
    final blocks = rows.isEmpty || rows.length <= size
        ? [rows]
        : [
            for (var i = 0; i < rows.length; i += size)
              rows.sublist(i, i + size > rows.length ? rows.length : i + size),
          ];
    int? first, previous;
    for (var n = 0; n < blocks.length; n++) {
      final id = await imports.create(
        playlistId: playlistId,
        sourceName: blocks.length == 1
            ? label
            : '$label (${n + 1}/${blocks.length})',
        rows: blocks[n],
        sourceKind: csv.kind,
        folderPath: options.folderPath,
        numberFiles: options.numberFiles,
        linkOnly: options.linkOnly,
        planFirst: options.planFirst,
        fetchCovers: options.fetchCovers,
      );
      if (options.downloadToo) await flags.rememberDownloadToo(id);
      first ??= id;
      if (previous != null) {
        // Waits for the block before it: the playlist order stays right.
        await imports.setStatus(id, ImportStatus.paused);
        _nextBlock[previous] = id;
      }
      previous = id;
    }
    _etas.of(first!).start();
    if (rows.isEmpty) {
      await imports.setStatus(first, ImportStatus.finished);
      _emit(ImportEvent(ImportEventKind.completed, first));
    } else {
      _runner.kick();
    }
    return first;
  }

  /// Starts a playlist from videos that are already known (a pasted YouTube
  /// playlist or channel): nothing is searched, each row downloads the video
  /// it came from, in the order given, with the usual pause, resume and cancel.
  /// Videos already in the library are linked, not downloaded again.
  Future<int> startFromResults(
    String name,
    List<YtResult> results, {
    ImportOptions options = const ImportOptions(),
    String sourceKind = 'youtube',
  }) async {
    final label = name.trim().isEmpty ? 'YouTube' : name.trim();
    final playlistId = await playlists.create(label);
    final rows = [
      for (var i = 0; i < results.length; i++) rowFromResult(i, results[i]),
    ];
    final id = await imports.create(
      playlistId: playlistId,
      sourceName: label,
      rows: rows,
      sourceKind: sourceKind,
      folderPath: options.folderPath,
      numberFiles: options.numberFiles,
      linkOnly: options.linkOnly,
      fetchCovers: options.fetchCovers,
      presets: {
        for (var i = 0; i < results.length; i++)
          i: (
            videoId: results[i].id,
            candidates: encodeCandidates([ScoredCandidate(results[i], 1)]),
            score: 1.0,
          ),
      },
    );
    if (options.downloadToo) await flags.rememberDownloadToo(id);
    _etas.of(id).start();
    if (rows.isEmpty) {
      await imports.setStatus(id, ImportStatus.finished);
      _emit(ImportEvent(ImportEventKind.completed, id));
    } else {
      _runner.kick();
    }
    return id;
  }

  /// The row a listed video stands for: its title read as «Artist - Title»,
  /// with the channel as the artist when the title does not say.
  static ImportRow rowFromResult(int index, YtResult r) {
    final c = cleanSearchQuery(r.title, r.channel);
    final artist = r.artists.isNotEmpty
        ? r.artists
        : [if (c.artist.isNotEmpty) c.artist];
    return ImportRow(
      index: index,
      title: c.title.isEmpty ? r.title : c.title,
      artists: artist,
      durationMs: r.duration?.inMilliseconds,
      album: r.album,
    );
  }

  // ---- sync ---------------------------------------------------------------

  /// What a sync of [csv] into [playlistId] would add and take out.
  Future<ImportDiff> previewSync(ImportedPlaylist csv, int playlistId) =>
      _sync.diffFor(csv, playlistId);

  /// Makes [playlistId] follow [csv]: new rows are imported, rows that left the
  /// file leave the playlist (their files and library entries stay), and the
  /// order is the file's. Tracks added by hand are kept. Returns the new import.
  Future<int> sync(
    ImportedPlaylist csv,
    int playlistId, {
    ImportOptions options = const ImportOptions(),
  }) async {
    final rows = ImportSyncReader.withAbsoluteLocations(csv);
    final diff = await _sync.diffFor(csv, playlistId);
    for (final gone in diff.removed) {
      await playlists.removeTrack(playlistId, gone.trackId!);
      await imports.setItem(
        gone.importId,
        gone.rowIndex,
        status: ImportItemStatus.removed,
      );
    }
    final label = await playlists.nameOf(playlistId) ?? csv.name;
    // The new import holds the whole file: the rows kept from before are
    // already linked, so a new row lands next to its neighbours in the file.
    final id = await imports.create(
      playlistId: playlistId,
      sourceName: label,
      rows: rows,
      sourceKind: csv.kind,
      folderPath: options.folderPath,
      numberFiles: options.numberFiles,
      linkOnly: options.linkOnly,
      planFirst: options.planFirst,
      fetchCovers: options.fetchCovers,
    );
    for (final k in diff.kept) {
      await imports.setItem(
        id,
        k.fresh.index,
        status: ImportItemStatus.linked,
        trackId: Value(k.old.trackId),
        note: const Value(ImportNote.unchanged),
      );
    }
    for (final k in diff.parked) {
      await imports.setItem(
        id,
        k.fresh.index,
        status: k.old.state,
        videoId: Value(k.old.videoId),
        candidates: Value(k.old.candidates),
        score: Value(k.old.score),
        note: Value(k.old.note),
      );
    }
    await playlists.reorderBy(playlistId, {
      for (final k in diff.kept) k.old.trackId!: k.fresh.index,
    });
    if (options.downloadToo) await flags.rememberDownloadToo(id);
    _etas.of(id).start();
    if (diff.added.isEmpty) {
      await imports.setStatus(id, ImportStatus.finished);
      _emit(ImportEvent(ImportEventKind.completed, id));
    } else {
      _runner.kick();
    }
    return id;
  }

  // ---- user actions -------------------------------------------------------

  Future<void> pause(int importId) async {
    final imp = await imports.get(importId);
    if (imp?.state == ImportStatus.running) {
      await imports.setStatus(importId, ImportStatus.paused);
      _etas.pause(importId);
    }
    _waits.wakeUp();
  }

  Future<void> resume(int importId) async {
    final imp = await imports.get(importId);
    if (imp == null || imp.state != ImportStatus.paused) return;
    await imports.setStatus(importId, ImportStatus.running);
    _etas.of(importId).start();
    // «Riprendi» during a wait means «try now».
    _waits.resetRetries();
    _waits.wakeUp();
    _runner.kick();
  }

  /// Stops searching and drops the downloads still waiting; tracks already
  /// downloaded stay in the playlist.
  Future<void> cancel(int importId) async {
    _nextBlock.remove(importId);
    await imports.setStatus(importId, ImportStatus.cancelled);
    await flags.forgetDownloadToo(importId);
    cancelDownloads((i) => parseImportTag(i.tag)?.$1 == importId);
    _waits.wakeUp();
  }

  /// "Retry all": rows not found or failed are searched again.
  Future<void> retry(int importId) async {
    await imports.resetItems(importId, {
      ImportItemStatus.notFound,
      ImportItemStatus.failed,
    });
    await imports.setStatus(importId, ImportStatus.running);
    _runner.kick();
  }

  Future<void> skip(int importId, int rowIndex) => imports.setItem(
    importId,
    rowIndex,
    status: ImportItemStatus.skipped,
    candidates: const Value(null),
  );

  /// Download [result] for a row (a candidate picked by the user, or one found
  /// with the normal search).
  Future<void> download(int importId, int rowIndex, YtResult result) async {
    final it = await imports.item(importId, rowIndex);
    if (it == null) return;
    final imp = await imports.get(importId);
    // One song of a cancelled import must not bring back the others.
    if (imp?.state == ImportStatus.cancelled) await imports.skipWaiting(importId);
    await downloads.queue(it.toRow(), importId, result);
    if (imp != null && imp.state != ImportStatus.running) {
      await imports.setStatus(importId, ImportStatus.running);
    }
  }

  bool _recovered = false;

  /// App start: a block still «running» in the database was cut off by the app
  /// closing (a user pause is stored as paused), so it goes on by itself; the
  /// paused ones, and the blocks waiting in a chain, stay as they are.
  Future<void> recoverAfterRestart() async {
    if (_recovered) return; // the shell may rebuild its listener mid-session
    _recovered = true;
    final cut = [for (final i in await _runner.runningImports()) i.id];
    await imports.recoverAfterRestart();
    for (final id in cut) {
      await resume(id);
    }
  }

  // ---- planning -----------------------------------------------------------

  /// The user picked another of the planned candidates for a row.
  Future<void> choosePlanned(
    int importId,
    int rowIndex,
    ImportCandidate choice,
  ) => imports.setItem(
    importId,
    rowIndex,
    status: ImportItemStatus.planned,
    videoId: Value(choice.id),
    score: Value(choice.score),
  );

  /// «Scarica N brani»: every planned row goes back to the engine as already
  /// decided, so the usual throttling and pausing apply. Returns how many.
  Future<int> startPlanned(int importId) async {
    var n = 0;
    for (final it in await imports.items(importId)) {
      if (it.state != ImportItemStatus.planned) continue;
      await imports.setItem(
        importId,
        it.rowIndex,
        status: ImportItemStatus.pending,
      );
      n++;
    }
    await imports.setStatus(importId, ImportStatus.running);
    _etas.of(importId).start();
    _runner.kick();
    return n;
  }

  /// The user confirms a downloaded file whose length differed from the CSV.
  Future<void> keepDownloaded(int importId, int rowIndex) =>
      imports.setItem(importId, rowIndex, status: ImportItemStatus.downloaded);

  /// The blocks [importId] belongs to, in order (just itself when the import
  /// was made in one piece).
  Future<List<PlaylistImport>> chainOf(int importId) async {
    final imp = await imports.get(importId);
    if (imp == null) return const [];
    final chains = groupImportChains(await imports.forPlaylist(imp.playlistId));
    return chains.firstWhere(
      (c) => c.any((i) => i.id == importId),
      orElse: () => [imp],
    );
  }

  /// Pause for the whole import: the block that runs stops, the next ones wait.
  Future<void> pauseChain(int importId) async {
    for (final b in await chainOf(importId)) {
      if (b.state == ImportStatus.running) await pause(b.id);
    }
  }

  /// Goes on from the first block not finished; the others follow by themselves.
  Future<void> resumeChain(int importId) async {
    for (final b in await chainOf(importId)) {
      if (b.state == ImportStatus.paused) {
        await resume(b.id);
        return;
      }
    }
  }

  /// Cancels every block not finished yet; what was downloaded stays.
  Future<void> cancelChain(int importId) async {
    for (final b in await chainOf(importId)) {
      if (b.state == ImportStatus.running || b.state == ImportStatus.paused) {
        await cancel(b.id);
      }
    }
  }

  /// One chain at a time: [act] on the first block of every unfinished import.
  /// A block that ends meanwhile starts the next one of its chain, so the pass
  /// repeats on the chains still running (a few times at most).
  Future<void> _eachChain(Future<void> Function(int id) act) async {
    var chains = groupImportChains(await imports.watchUnfinished().first);
    for (var round = 0; round < 5 && chains.isNotEmpty; round++) {
      for (final c in chains) {
        try {
          await act(c.first.id);
        } on Object catch (e, st) {
          AppLog.w('import ${c.first.id}: bulk action failed', e, st);
        }
      }
      chains = [
        for (final c in groupImportChains(await imports.watchUnfinished().first))
          if (c.any((b) => b.state == ImportStatus.running)) c,
      ];
    }
  }

  /// «Ferma tutto»: pauses every import in progress.
  Future<void> pauseAll() => _eachChain(pauseChain);

  /// «Annulla tutto»: cancels every import in progress; what was downloaded stays.
  Future<void> cancelAll() => _eachChain(cancelChain);

  void _emit(ImportEvent e) {
    if (!_events.isClosed) _events.add(e);
  }
}
