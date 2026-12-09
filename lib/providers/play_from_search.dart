part of 'player_controller.dart';

mixin _PlayFromSearch {
  bool get inJam;
  Future<JamAddResult> Function(List<int>)? get addToJam;
  SimilarSession get _similar;
  void _onlineToJam(YtResult r);
  Future<int?> _idOrLog(YtResult r);
  Future<void> _start(
    List<int> ids,
    int at,
    PlayContext? context, {
    bool? shuffle,
  });

  /// A pick in Search (D-429): [track] (library) or [online] plays at once,
  /// alone; then the songs similar to it follow, from the radio, library and
  /// online mixed, and keep coming while it plays (D-467). The old queue is
  /// dropped. In a Jam it only joins the shared queue. True when similar
  /// songs came; false: only the pick plays; null: nothing to tell (no song
  /// to play, or another pick or queue took over meanwhile).
  Future<bool?> playFromSearch({Track? track, YtResult? online}) async {
    if (inJam) {
      if (track != null) await addToJam?.call([track.id]);
      if (online != null) _onlineToJam(online);
      return false;
    }
    final id = track?.id ?? await _idOrLog(online!);
    if (id == null) return null;
    // Not awaited: a stream may take minutes to load and the radio need not wait.
    unawaited(
      _start(
        [id],
        0,
        const PlayContext(PlayContextKind.search),
        shuffle: false,
      ).catchError(
        (Object e, StackTrace st) => AppLog.w('search pick not played', e, st),
      ),
    );
    return _similar.run(id: id, track: track, online: online);
  }
}
