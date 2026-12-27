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

/// The files the app downloaded, by path (one set for every row).
final downloadedPathsProvider = Provider<Set<String>>(
  (ref) => ref.watch(downloadIndexProvider).value?.paths.toSet() ?? const {},
);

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

DownloadStatus? _status(List<DownloadItem> all, List<String> keys) =>
    all.where((d) => keys.contains(d.result.indexKey)).lastOrNull?.status;

/// The live state of one song; each mark rebuilds only when its own answer changes.
MarkState watchMarkState(WidgetRef ref, MarkSubject s) {
  if (ref.watch(markFlagsProvider.select((f) => f.busy.contains(s.id)))) return MarkState.saving;
  final path = s.path;
  if (path != null) {
    return ref.watch(downloadedPathsProvider.select((p) => p.contains(path))) ? MarkState.downloaded : MarkState.userFile;
  }
  final download = ref.watch(downloadsProvider.select((d) => _status(d, s.keys)));
  if (download == DownloadStatus.queued ||
      download == DownloadStatus.downloading ||
      download == DownloadStatus.waitingRetry) {
    return MarkState.saving;
  }
  if (ref.watch(downloadIndexProvider.select((i) => s.keys.any((k) => i.value?.pathForKey(k) != null)))) {
    return MarkState.downloaded;
  }
  if (ref.watch(savedStreamKeysProvider.select((v) => s.keys.any((k) => v.value?.contains(k) ?? false)))) {
    return MarkState.saved;
  }
  if (s.owned) return MarkState.userFile;
  final failed = ref.watch(markFlagsProvider.select((f) => f.failed.contains(s.id)));
  return failed || download == DownloadStatus.failed ? MarkState.error : MarkState.add;
}
