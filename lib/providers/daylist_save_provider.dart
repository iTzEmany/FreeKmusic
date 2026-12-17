import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../data/db/app_database.dart' show Playlist;
import 'daylist_providers.dart';
import 'database_providers.dart';
import 'dislike_store_provider.dart';

/// «Salva come playlist» of the daylist (F-1519): a fixed copy of the songs it shows.
class DaylistSave {
  DaylistSave(this._ref);

  final Ref _ref;

  /// Makes a playlist called [name] (or the next free «name (2)») from [d], the daylist as the user saw it:
  /// own songs by id, suggested ones as shadow rows, in daylist order, without the ones blocked since.
  /// Null (and a log line) when it fails or nothing is left to save.
  Future<Playlist?> save(DaylistState d, String name) async {
    try {
      final store = _ref.read(dislikeStoreProvider);
      await store.load();
      final streams = _ref.read(streamRowRepositoryProvider);
      final ids = <int>[];
      for (final i in withoutBlocked(d, store).result.items) {
        final s = i.suggestion;
        ids.add(s == null ? i.track!.id : await streams.ensureStreamRow(s.result));
      }
      if (ids.isEmpty) return null;
      final id = await _ref.read(playlistRepositoryProvider).createWithStreams(name, ids);
      final db = _ref.read(databaseProvider);
      return await (db.select(db.playlists)..where((p) => p.id.equals(id))).getSingle();
    } on Object catch (e, st) {
      AppLog.w('daylist: could not save as playlist', e, st);
      return null;
    }
  }
}

final daylistSaveProvider = Provider<DaylistSave>(DaylistSave.new);
