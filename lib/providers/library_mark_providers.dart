import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/online/yt_types.dart' show YtResult;
import '../data/db/app_database.dart' show Track;
import '../data/repositories/stream_key.dart' show keyOfStreamPath, streamResultOfRow;
import '../data/repositories/track_kinds.dart';
import '../services/online/ytdlp/download_queue.dart';
import 'library_add_providers.dart' show savedStreamKeysProvider;
import 'youtube_providers.dart' show downloadIndexProvider, downloadsProvider;

/// What the «+»/check mark of one song stands on (270.11): the stream [keys] of a streamed or
/// online song (the first one names it), or the [path] of a library file.
class MarkSubject {
  const MarkSubject({this.keys = const [], this.path, this.result, this.owned = false, this.add});

  MarkSubject.online(YtResult r, {this.owned = false, List<String>? keys, this.add})
    : keys = keys ?? [r.indexKey],
      path = null,
      result = r;

  final List<String> keys;
  final String? path;

  /// What «+» saves.
  final YtResult? result;

  /// Already among the user's own files (another video): a check, never removable here.
  final bool owned;

  /// Replaces the plain save (a Jam song, a player entry); same answer as `LibraryAdder.add`.
  final Future<bool?> Function()? add;

  String get id => path ?? keys.first;

  /// Null for what has no mark: episodes and radios (a radio is an online entry without a result).
  static MarkSubject? of(Track t, {YtResult? entry, Future<bool?> Function()? add}) {
    if (t.kind == kEpisodeKind) return null;
    if (t.queueId.isOnline) return entry == null ? null : MarkSubject.online(entry, add: add);
    if (t.kind != kStreamKind) return MarkSubject(path: t.path);
    final key = keyOfStreamPath(t.path);
    return key == null ? null : MarkSubject(keys: [key], result: streamResultOfRow(key, t), add: add);
  }
}

enum MarkState {
  add,
  saving,

  /// In the library, streaming only.
  saved,

  /// In the library with a file the app downloaded.
  downloaded,

  /// A file of the user's: a mark only, never removed from here.
  userFile,
  error,
}

typedef MarkFlags = ({Set<String> busy, Set<String> failed});

/// Saves and removals in progress or failed, by [MarkSubject.id]: shared by every mark of the same song.
class MarkFlagsNotifier extends Notifier<MarkFlags> {
  @override
  MarkFlags build() => (busy: const {}, failed: const {});

  void start(Iterable<String> ids) =>
      state = (busy: {...state.busy, ...ids}, failed: state.failed.difference(ids.toSet()));

  void end(Iterable<String> ids, {Iterable<String> failed = const []}) =>
      state = (busy: state.busy.difference(ids.toSet()), failed: {...state.failed, ...failed});
}

final markFlagsProvider = NotifierProvider<MarkFlagsNotifier, MarkFlags>(MarkFlagsNotifier.new);

/// Everything a mark reads, as sets and maps built once per change: one mark costs its own keys only,
/// however long the download list or the library is.
typedef MarkSources = ({
  MarkFlags flags,
  Set<String> paths,
  Set<String> downloaded,
  Set<String> saved,
  Map<String, DownloadItem> downloads,
});

final markSourcesProvider = Provider<MarkSources>((ref) {
  final index = ref.watch(downloadIndexProvider).value;
  return (
    flags: ref.watch(markFlagsProvider),
    paths: {...?index?.paths},
    downloaded: {for (final e in index?.entries ?? const <MapEntry<String, String>>[]) e.key},
    saved: ref.watch(savedStreamKeysProvider).value ?? const {},
    // The latest item of a key wins.
    downloads: {for (final d in ref.watch(downloadsProvider)) d.result.indexKey: d},
  );
});

/// The state of one song.
MarkState markStateOf(MarkSources m, MarkSubject s) {
  if (m.flags.busy.contains(s.id)) return MarkState.saving;
  final path = s.path;
  if (path != null) return m.paths.contains(path) ? MarkState.downloaded : MarkState.userFile;
  var failed = m.flags.failed.contains(s.id);
  for (final k in s.keys) {
    switch (m.downloads[k]?.status) {
      case DownloadStatus.queued || DownloadStatus.downloading || DownloadStatus.waitingRetry:
        return MarkState.saving;
      case DownloadStatus.failed:
        failed = true;
      case _:
    }
  }
  if (s.keys.any(m.downloaded.contains)) return MarkState.downloaded;
  // Before «saved»: a download saves the row first, and its failure must not look done.
  if (failed) return MarkState.error;
  if (s.keys.any(m.saved.contains)) return MarkState.saved;
  return s.owned ? MarkState.userFile : MarkState.add;
}
