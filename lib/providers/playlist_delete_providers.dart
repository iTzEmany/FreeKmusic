import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/playlist_ref.dart';
import '../data/repositories/playlist_repository.dart' show PlaylistSummary;
import 'database_providers.dart' show playlistRepositoryProvider;
import 'playlist_ops.dart';
import 'settings_providers.dart';

export '../data/playlist_ref.dart';

/// Forgets what the settings keep for [target]: sort order, «Casuale» mode, similar-songs switch, Offline mark.
/// [uuid] is the one of a normal playlist (read before the row goes).
void forgetPlaylist(SettingsNotifier settings, PlaylistRef target, {String? uuid}) {
  final key = target.settingsKey;
  final mark = target.offlineMark(uuid);
  settings.update((s) => s.copyWith(
    playlistSorts: {...s.playlistSorts}..remove(key),
    playlistShuffles: {...s.playlistShuffles}..remove(key),
    smartMixOff: target.kind == PlaylistKind.smart ? ({...s.smartMixOff}..remove(target.id)) : s.smartMixOff,
    offlinePlaylists: [for (final e in s.offlinePlaylists) if (e != mark) e],
  ));
}

/// How long «Annulla» works after a playlist is deleted (D-784).
const playlistDeleteDelay = Duration(seconds: 10);

/// Injectable so tests need not wait 10 s of real time (the database is real).
final playlistDeleteDelayProvider = Provider<Duration>((_) => playlistDeleteDelay);

/// Playlists deleted but not yet removed from the database. Nothing is written
/// until the timer ends (no tombstone before, R101); closing the app keeps the
/// playlist (D-785, R105). The lists filter these out.
class PendingPlaylistDeletes extends Notifier<Set<PlaylistRef>> {
  final _timers = <PlaylistRef, Timer>{};

  @override
  Set<PlaylistRef> build() {
    ref.onDispose(() {
      for (final t in _timers.values) {
        t.cancel();
      }
      _timers.clear();
    });
    return const {};
  }

  bool isPending(PlaylistRef r) => _timers.containsKey(r);

  void request(PlaylistRef r) {
    if (_timers.containsKey(r)) return;
    state = {...state, r};
    _timers[r] = Timer(ref.read(playlistDeleteDelayProvider), () => commit(r));
  }

  /// False when [r] is not waiting any more (already deleted for good): nothing to bring back.
  bool undo(PlaylistRef r) {
    final t = _timers.remove(r);
    if (t == null) return false;
    t.cancel();
    state = {...state}..remove(r);
    return true;
  }

  /// Deletes now instead of at the end of the wait (the «Annulla» notice went away). No-op unless pending.
  Future<void> commit(PlaylistRef r) async {
    final t = _timers.remove(r);
    if (t == null) return;
    t.cancel();
    try {
      final ops = ref.read(playlistOpsProvider);
      final settings = ref.read(settingsProvider.notifier);
      if (r.kind == PlaylistKind.normal) {
        final uuid = await ops.uuidOf(r.id);
        await ops.delete(r.id);
        forgetPlaylist(settings, r, uuid: uuid);
      } else {
        await ops.deleteSmart(r.id);
        forgetPlaylist(settings, r);
      }
    } catch (e, s) {
      AppLog.e('playlist delete failed', e, s);
    }
    state = {...state}..remove(r);
  }
}

final pendingPlaylistDeletesProvider = NotifierProvider<PendingPlaylistDeletes, Set<PlaylistRef>>(
  PendingPlaylistDeletes.new,
);

/// Every list reads this: playlists waiting out their «Annulla» are left out (R102).
final playlistsProvider = StreamProvider<List<PlaylistSummary>>((ref) {
  final pending = ref.watch(pendingPlaylistDeletesProvider);
  return ref.watch(playlistRepositoryProvider).watchAll().map((all) => [
    for (final p in all)
      if (!pending.contains(PlaylistRef(PlaylistKind.normal, p.playlist.id))) p,
  ]);
});
