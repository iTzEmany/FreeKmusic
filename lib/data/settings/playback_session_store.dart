import 'dart:convert';

import '../../core/app_log.dart';
import '../../core/play_repeat.dart';
import 'codecs/settings_reader.dart';
import 'key_value_store.dart';
import 'playback_session.dart';
import 'pref_keys.dart';

/// The last playback session and the queue set aside during a Jam: JSON values (F-1301) and the 1.9.0 loose keys.
class PlaybackSessionStore {
  PlaybackSessionStore(this._r, this._prefs);

  final SettingsReader _r;
  final KeyValueStore _prefs;

  /// The session key first; a file from before 191 (or a damaged key) falls back to the ten loose keys.
  SavedPlayback readPlayback() {
    try {
      final raw = _r.get<String>(PrefKeys.playbackSession);
      if (raw != null) return SavedPlayback.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object catch (e, st) {
      AppLog.w('playback session unreadable, using the old keys', e, st);
    }
    return _readLegacyPlayback();
  }

  SavedPlayback _readLegacyPlayback() {
    final ids = (_r.get<List<String>>(PrefKeys.lastQueueIds) ?? const [])
        .map(int.tryParse)
        .whereType<int>()
        .toList();
    return SavedPlayback(
      queueIds: ids,
      index: _r.get<int>(PrefKeys.lastIndex) ?? 0,
      positionMs: _r.get<int>(PrefKeys.lastPositionMs) ?? 0,
      volume: _r.get<double>(PrefKeys.volume) ?? 1.0,
      shuffle: _r.get<bool>(PrefKeys.shuffle) ?? false,
      repeat: _r.enumOf(PlayRepeat.values, PrefKeys.repeat, PlayRepeat.off),
      contextKind: _r.get<int>(PrefKeys.lastContextKind),
      contextName: _r.get<String>(PrefKeys.lastContextName),
      // Not a string (a hand-edited file): no key, the queue still comes back.
      listKey: _r.peek(PrefKeys.lastListKey) is String ? _r.get<String>(PrefKeys.lastListKey) : null,
      userAhead: _r.get<int>(PrefKeys.lastQueueUser) ?? 0,
    );
  }

  /// The whole session in ONE set (F-1301); the ten old keys stay as the last 1.9.0 wrote them.
  Future<void> writePlayback(SavedPlayback s) =>
      _prefs.setString(PrefKeys.playbackSession, jsonEncode(s.toJson()));

  /// The queue and shuffle mode a restart in the middle of a Jam must find (D-341);
  /// an empty queue means: only the mode. [plus]: Shuffle+ rather than plain shuffle.
  ({SavedPlayback queue, bool plus})? readJamAside() {
    final raw = _r.get<String>(PrefKeys.jamAside);
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return (
      queue: SavedPlayback(
        queueIds: [for (final i in j['ids'] as List) i as int],
        index: j['index'] as int,
        positionMs: j['ms'] as int,
        shuffle: j['shuffle'] as bool,
      ),
      plus: j['plus'] as bool,
    );
  }

  Future<void> writeJamAside(SavedPlayback q, {required bool plus}) =>
      _prefs.setString(
        PrefKeys.jamAside,
        jsonEncode({
          'ids': q.queueIds,
          'index': q.index,
          'ms': q.positionMs,
          'shuffle': q.shuffle,
          'plus': plus,
        }),
      );

  Future<void> clearJamAside() => _prefs.remove(PrefKeys.jamAside);
}
