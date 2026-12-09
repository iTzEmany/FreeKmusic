import 'player_streams.dart' show audioHandlerProvider, onlineEntriesProvider;
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:path/path.dart' as p;

import '../core/app_log.dart';
import '../core/constants.dart' show kEnableYoutube;
import '../core/files/part_file.dart';
import '../core/fire_and_log.dart';
import '../core/paths.dart';
import '../core/platform.dart';
import '../core/storage_volumes.dart' show effectiveLocation, sdRootOf;
import '../data/db/app_database.dart';
import '../data/repositories/folder_repository.dart';
import '../services/import/playlist_import_service.dart' show parseImportTag;
import '../services/online/ytdlp/android_yt_dlp_service.dart';
import '../services/online/search/direct_search_service.dart';
import '../services/online/ytdlp/download_index.dart';
import '../services/online/ytdlp/download_queue.dart';
import '../services/online/catalog/innertube_client.dart';
import '../services/files/media_publisher.dart';
import '../services/online/net/retry_policy.dart';
import '../services/online/ytdlp/youtube_service.dart';
import '../core/online/yt_types.dart';
import '../services/online/ytdlp/yt_dlp_process_service.dart';
import '../services/online/ytdlp/yt_dlp_version.dart';
import '../services/stream/stream_promoter.dart' show StreamPromoteException;
import 'database_providers.dart';
import 'library_providers.dart';
import 'online_providers.dart';
import 'pending_playlist_adds.dart' show addToPlaylistTag, parseAddToPlaylistTag;
import 'settings_providers.dart';
import 'stream_providers.dart' show streamPromoterProvider;
import 'yt_dlp_update_providers.dart' show locateYtDlp, ytDlpUpdateProvider;
import 'ytm_catalog_providers.dart' show ytmCatalogProvider;
import '../core/audio/queue_id.dart';

/// The videos of a pasted playlist or channel address, read once per address.
final playlistListingProvider =
    FutureProvider.autoDispose.family<PlaylistListing, String>(
  (ref, url) => ref.read(youtubeServiceProvider).listPlaylist(url),
  // A failure is shown with its own «Riprova»: no silent retries behind a spinner.
  retry: (_, _) => null,
);

/// yt-dlp: the desktop executable or the copy embedded in the Android app.
YoutubeService createYtDlpService() => isAndroid
    ? AndroidYtDlpService()
    : YtDlpProcessService(locate: locateYtDlp);

final ytDlpServiceProvider = Provider<YoutubeService>((ref) {
  final s = createYtDlpService();
  ref.onDispose(s.close);
  return s;
});

/// Searches with one direct request, everything else with yt-dlp.
final innerTubeClientProvider = Provider<InnerTubeClient>((ref) {
  final c = InnerTubeClient();
  ref.onDispose(c.close);
  return c;
});

final youtubeServiceProvider = Provider<YoutubeService>((ref) {
  final s = DirectSearchService(
    ref.watch(ytDlpServiceProvider),
    ref.watch(innerTubeClientProvider),
    catalog: ref.watch(ytmCatalogProvider),
  );
  return s;
});

/// What `yt-dlp --version` said; [outdated] drives the banner on desktop.
class YtDlpStatus {
  const YtDlpStatus(this.version);

  final String? version;
  bool get outdated => isYtDlpOutdated(version);
}

final ytDlpStatusProvider = FutureProvider<YtDlpStatus>((ref) async {
  final v = await ref.watch(youtubeServiceProvider).toolVersion();
  // Desktop builds ship no yt-dlp: fetch it (or a fresh one) in the background.
  // Not in `flutter test`, which must never reach the network.
  if (kEnableYoutube && isDesktop && !Platform.environment.containsKey('FLUTTER_TEST')) {
    unawaited(Future(() {
      if (ref.mounted) ref.read(ytDlpUpdateProvider.notifier).autoUpdate(v); // the provider may be gone by now
    }));
  }
  return YtDlpStatus(v);
});

class _PruneOnce {
  bool done = false;
}

final _downloadIndexPruned = Provider<_PruneOnce>((_) => _PruneOnce());

/// The index of downloaded files. Pruned once per process (not on every reload: a file hidden for a moment, e.g.
/// by a missing permission, would empty it); «Libera spazio» prunes by itself. An entry forgotten by
/// `containsOnDisk` invalidates it, so the UI that watches it follows.
final FutureProvider<DownloadIndex> downloadIndexProvider = FutureProvider<DownloadIndex>((ref) async {
  var disposed = false;
  ref.onDispose(() => disposed = true);
  final idx = DownloadIndex(
    DownloadIndex.defaultFile(await appSupportDir()),
    onForget: () {
      if (!disposed) ref.container.invalidate(downloadIndexProvider); // via the container: a provider may not depend on itself
    },
  );
  await idx.load();
  final once = ref.read(_downloadIndexPruned);
  if (!once.done) {
    once.done = true;
    await idx.pruneGone(); // files deleted outside the app
  }
  return idx;
});

final mediaPublisherProvider = Provider<MediaPublisher>(
    (ref) => MediaPublisher(volume: () => effectiveLocation(ref.read(settingsProvider).downloadLocation)));

/// Destination folder for downloads (`<Music>/FreeKmusic`), registered as a
/// scanned folder. On Android it is the public folder the files are published
/// to; the download itself happens in [downloadWorkDir].
///
/// [location] is the «download location» setting (D-579): on Android the app
/// folder of an SD volume, on desktop a chosen folder; empty = the default.
Future<(Directory, Folder)?> resolveDownloadFolder(FolderRepository repo, {required String location}) async {
  location = await effectiveLocation(location); // a removed card falls back to internal
  final sd = isAndroid ? sdRootOf(location) : null;
  if (isAndroid && !await publishesToMediaStore()) {
    // D-567: Android 10 and older keep the 1.5.1 folder (app files, own library folder); on the SD its app folder.
    final base = location.isNotEmpty ? location : (await androidAppMusicDir())!;
    final dir = Directory(p.join(base, 'Music'))..createSync(recursive: true);
    return (dir, await repo.add(dir.path));
  }
  final (dir, library) = switch ((sd, location)) {
    (final root?, _) => (Directory(p.join(root, 'Music', 'FreeKmusic')), p.join(root, 'Music')),
    (_, final l) when !isAndroid && l.isNotEmpty => (Directory(l), l),
    _ => (Directory((await resolveDefaultFolders()).downloads), (await resolveDefaultFolders()).library),
  };
  return (dir, await libraryFolderFor(repo, dir.path, library));
}

/// The library folder [dir] is scanned from: one that contains it already (no
/// second folder, no double scan), else [library] (the parent, as the startup default would add it).
Future<Folder> libraryFolderFor(FolderRepository repo, String dir, String library) async {
  for (final f in await repo.getAll()) {
    if (p.isWithin(f.path, dir) || p.equals(f.path, dir)) return f;
  }
  return repo.add(library);
}


/// Where received files are written: Android 11+ refuses the public folder, so the work folder.
Future<Directory> receiveDir(String publicBase) async {
  final through = await publishesToMediaStore();
  final dir = Directory(p.join(through ? (await downloadWorkDir()).path : publicBase, 'Ricevuti'));
  // Once per session and folder (a leftover `.part` never completes); a failed sweep is not cached, the next receive retries.
  await (_staleReceive[dir.path] ??= dir.create(recursive: true).then(removeStalePartFiles)).onError<Object>((e, st) { _staleReceive.remove(dir.path); Error.throwWithStackTrace(e, st); });
  return dir;
}

final _staleReceive = <String, Future<void>>{};

/// Publishes a received file (a no-op below Android 11); a refused publish drops the work copy.
Future<String> publishReceived(T Function<T>(ProviderListenable<T>) read, String path) async {
  try {
    return await read(mediaPublisherProvider).publish(path);
  } on Object {
    try {
      await File(path).delete();
    } on FileSystemException catch (e, st) {
      AppLog.w('work copy not removed: $path', e, st);
    }
    rethrow;
  }
}

/// Any `.part` found before the first download of a session belongs to a
/// download that was interrupted (app killed) and will never be completed.
/// Never call it while downloads are running.
Future<void> removeStalePartFiles(Directory dir) async {
  await PartFile.sweep(dir);
}

class DownloadsNotifier extends Notifier<List<DownloadItem>> {
  late final DownloadQueue _queue;

  /// The one-off cleanup of leftovers; later downloads just wait for it.
  Future<void>? _stale;
  final _settled = StreamController<DownloadItem>.broadcast();

  /// Every item that finished (done, failed or cancelled), after the file was
  /// scanned into the library.
  Stream<DownloadItem> get settled => _settled.stream;

  /// Songs that joined the library from the stream cache (no queue item).
  Stream<YtResult> get promoted => _promoted.stream;
  final _promoted = StreamController<YtResult>.broadcast();

  Future<void> _dropWorkCopy(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException catch (e, st) {
      AppLog.w('work copy not removed: $path', e, st);
    }
  }

  @override
  List<DownloadItem> build() {
    final yt = ref.watch(youtubeServiceProvider);
    Folder? folder;
    _queue = DownloadQueue(
      maxParallel: ref.read(settingsProvider).downloadParallel,
      retryPolicy: RetryPolicy(),
      downloader: (r, dir, cancel) {
        final s = ref.read(settingsProvider);
        return yt.download(r, dir,
            cancel: cancel,
            options: DownloadOptions(
              rateLimitKBps: s.downloadRateLimitKBps,
              format: s.downloadFormat,
              quality: s.downloadQuality,
            ));
      },
      outDir: () async {
        final res = await resolveDownloadFolder(
          ref.read(folderRepositoryProvider),
          location: ref.read(settingsProvider).downloadLocation,
        );
        folder = res?.$2;
        final dir = await publishesToMediaStore() ? await downloadWorkDir() : res?.$1;
        if (dir != null) await (_stale ??= removeStalePartFiles(dir));
        return dir;
      },
      onChanged: (items) => state = items,
      onSettled: (item) {
        if (!_settled.isClosed) _settled.add(item);
      },
      onDownloaded: (workPath) async {
        final f = folder;
        if (f == null) return null;
        // Android: the finished file goes public now (the tags are written on that copy).
        final String path;
        try {
          path = await ref.read(mediaPublisherProvider).publish(workPath);
        } on Object {
          await _dropWorkCopy(workPath); // no orphan in download-work
          rethrow;
        }
        await for (final _ in ref.read(libraryScannerProvider).scanFiles(f, [
          path,
        ])) {}
        final item = _queue.items.where((e) => e.path == workPath).firstOrNull;
        if (item != null) {
          final idx = await ref.read(downloadIndexProvider.future);
          await idx.add(item.result.id, path, source: item.result.source);
          await _mergeShadowRow(item.result, path);
          ref.invalidate(downloadIndexProvider); // after the merge: the menu reads the row it leaves
          _resyncPlayer();
        }
        // An import enriches its songs itself, after putting the CSV tags on.
        if (parseImportTag(item?.tag) == null) await _enrichAfterDownload(path);
        return path;
      },
    );
    ref.listen(settingsProvider.select((s) => s.downloadParallel),
        (_, n) => _queue.maxParallel = n);
    ref.onDispose(() {
      _queue.dispose();
      _settled.close();
      _promoted.close();
      _promoteErrors.close();
    });
    return const [];
  }

  Future<void> _enrichAfterDownload(String path) async {
    try {
      final id = await ref.read(trackRepositoryProvider).idForPath(path);
      if (id != null) afterDownload(ref, id);
    } on Object catch (e, st) {
      AppLog.w('auto enrich after download failed', e, st);
    }
  }

  /// The listens of the shadow row of a track that was streamed before (46.3).
  Future<void> _mergeShadowRow(YtResult r, String path) async {
    try {
      final tracks = ref.read(trackRepositoryProvider);
      final streamRows = ref.read(streamRowRepositoryProvider);
      final id = await tracks.idForPath(path);
      final gone = id == null ? null : await streamRows.mergeStreamRow(r.indexKey, id);
      if (id == null) return;
      await streamRows.setVideoId(id, r.indexKey);
      if (gone != null) ref.read(audioHandlerProvider).replaceQueueId(QueueId(gone), QueueId(id));
      // The entry now playing keeps streaming: point it at the library row, also when no shadow row existed.
      final online = ref.read(onlineEntriesProvider);
      for (final e in online?.idsOf(r) ?? const <QueueId>[]) {
        online!.bindRow(e, id);
      }
    } on Object catch (e, st) {
      AppLog.w('merge of the stream row failed for ${r.indexKey}', e, st);
    }
  }

  /// The song is a library track now: the player's queue stops prefetching it.
  void _resyncPlayer() {
    try {
      fireAndLog(ref.read(audioHandlerProvider).resyncPreparer(), 'player resync after download');
    } on Object catch (e) {
      AppLog.d('player not told about the download', e); // no player (tests)
    }
  }

  /// Why the last promotion from the stream cache failed (e.g. disk full).
  Stream<bool> get promoteErrors => _promoteErrors.stream; // true = disk full
  final _promoteErrors = StreamController<bool>.broadcast();

  /// A track already in the stream cache is moved to the downloads (R-10);
  /// anything else, and every import, goes to the queue as before.
  /// True when the song joined the library at once (no download started).
  Future<bool> add(YtResult r, {String? tag}) async {
    // Imports (any tag but addto:) always download.
    if (tag != null && parseAddToPlaylistTag(tag).isEmpty) {
      _queue.add(r, tag: tag);
      return false;
    }
    final idx = ref.read(downloadIndexProvider).value;
    if (idx != null && await idx.containsOnDisk(r.id, source: r.source)) {
      // Already a library file: never a second copy (`Title (2).m4a`).
      unawaited(_joinPlaylist(r, parseAddToPlaylistTag(tag)));
      return false;
    }
    if (_mergeIntoQueued(r, tag)) return false; // one job, both playlists
    // The same song already queued or downloading: never a second job (it would write the file back later).
    if (tag == null && _queue.items.any((e) => e.result.indexKey == r.indexKey && _isActive(e.status))) return false;
    final moving = _promoting[r.indexKey];
    if (moving != null) {
      // Double tap while it is moving: its playlists still count, as a join or on the queued job.
      if (await moving) {
        await _joinPlaylist(r, parseAddToPlaylistTag(tag));
      } else {
        _mergeIntoQueued(r, tag);
      }
      return false;
    }
    final run = _promoteOrQueue(r, tag);
    _promoting[r.indexKey] = run;
    return run.whenComplete(() => _promoting.remove(r.indexKey));
  }

  /// An `addto:` [tag] on a song already queued adds its playlists to that job instead of a second one.
  bool _mergeIntoQueued(YtResult r, String? tag) {
    final ids = parseAddToPlaylistTag(tag);
    if (ids.isEmpty) return false;
    return _queue.mergeTag(r.indexKey, (old) {
      final have = parseAddToPlaylistTag(old);
      if (old != null && have.isEmpty) return null; // an import tag stays
      return addToPlaylistTag({...have, ...ids}.toList());
    });
  }

  final _promoting = <String, Future<bool>>{};

  static bool _isActive(DownloadStatus s) =>
      s == DownloadStatus.queued || s == DownloadStatus.downloading || s == DownloadStatus.waitingRetry;

  Future<bool> _promoteOrQueue(YtResult r, String? tag) async {
    try {
      if (await ref.read(streamPromoterProvider).promote(r)) {
        ref.invalidate(downloadIndexProvider); // rows and player watch the index
        if (!_promoted.isClosed) _promoted.add(r); // the Registro line: a promotion has no queue item
        await _joinPlaylist(r, parseAddToPlaylistTag(tag));
        _resyncPlayer();
        return true;
      }
    } on StreamPromoteException catch (e) {
      AppLog.w('promotion failed: ${e.message}');
      if (!_promoteErrors.isClosed) _promoteErrors.add(e.noSpace);
      if (e.noSpace) return false; // a download would fail the same way
    } on Object catch (e, st) {
      AppLog.w('promotion failed, downloading instead', e, st);
    }
    final queued = _queue.items.any((e) => e.result.indexKey == r.indexKey && _isActive(e.status));
    if (ref.mounted && !(tag == null && queued)) _queue.add(r, tag: tag);
    return false;
  }

  /// A promoted song is a library track already: the playlist of an `addto:` tag takes it now.
  Future<void> _joinPlaylist(YtResult r, List<int> playlistIds) async {
    if (playlistIds.isEmpty) return;
    try {
      final path = await (await ref.read(downloadIndexProvider.future)).existingPathFor(r.id, source: r.source);
      final id = path == null ? null : await ref.read(trackRepositoryProvider).idForPath(path);
      if (id != null) {
        for (final p in playlistIds) {
          try {
            await ref.read(playlistRepositoryProvider).addTracks(p, [id]);
          } on Object catch (e, st) {
            AppLog.w('add to playlist $p after promotion failed for ${r.indexKey}', e, st);
          }
        }
      }
    } on Object catch (e, st) {
      AppLog.w('add to playlist after promotion failed for ${r.indexKey}', e, st);
    }
  }

  void cancel(int id) => _queue.cancel(id);
  void cancelWhere(bool Function(DownloadItem item) test) =>
      _queue.cancelWhere(test);
  void clearFinished() => _queue.clearFinished();
}

final downloadsProvider =
    NotifierProvider<DownloadsNotifier, List<DownloadItem>>(
      DownloadsNotifier.new,
    );

/// One failed promotion. No `==` on purpose: two identical messages are two
/// events, and a provider would drop the second as «unchanged».
class PromoteError {
  PromoteError({required this.noSpace});
  final bool noSpace;
}

/// Why a «Scarica» from the stream cache failed (shown by the app).
final promoteErrorsProvider = StreamProvider<PromoteError>(
  (ref) => ref.watch(downloadsProvider.notifier).promoteErrors.map((noSpace) => PromoteError(noSpace: noSpace)),
);
