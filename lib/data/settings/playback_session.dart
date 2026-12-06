import '../../core/play_repeat.dart';

/// The playback session as saved: one JSON value under `PrefKeys.playbackSession` (F-1301).
class SavedPlayback {
  const SavedPlayback({
    this.queueIds = const [],
    this.index = 0,
    this.positionMs = 0,
    this.volume = 1.0,
    this.shuffle = false,
    this.repeat = PlayRepeat.off,
    this.contextKind,
    this.contextName,
    this.listKey,
    this.userAhead = 0,
  });

  final List<int> queueIds;
  final int index, positionMs;

  /// Where the queue came from (`PlayContextKind.index` and the list's name);
  /// null in what older versions saved.
  final int? contextKind;
  final String? contextName;

  /// The key of the list that started the queue, kept only for the Home's
  /// «Casuale su tutto» (its lock outlives a restart, D-767).
  final String? listKey;

  /// Entries of the user block after the current one (absent in older saves = 0).
  final int userAhead;
  final double volume;
  final bool shuffle;
  final PlayRepeat repeat;

  /// Throws on a wrong-typed field: the reader then falls back to the old keys.
  factory SavedPlayback.fromJson(Map<String, dynamic> j) => SavedPlayback(
    queueIds: [for (final i in j['ids'] as List) i as int],
    index: j['index'] as int,
    positionMs: j['positionMs'] as int,
    volume: (j['volume'] as num).toDouble(),
    shuffle: j['shuffle'] as bool,
    repeat: PlayRepeat.values.asNameMap()[j['repeat']] ?? PlayRepeat.off,
    contextKind: j['contextKind'] as int?,
    contextName: j['contextName'] as String?,
    listKey: j['listKey'] as String?,
    userAhead: j['userAhead'] as int,
  );

  Map<String, Object?> toJson() => {
    'ids': queueIds,
    'index': index,
    'positionMs': positionMs,
    'volume': volume,
    'shuffle': shuffle,
    'repeat': repeat.name,
    'contextKind': contextKind,
    'contextName': contextName,
    'listKey': listKey,
    'userAhead': userAhead,
  };
}
