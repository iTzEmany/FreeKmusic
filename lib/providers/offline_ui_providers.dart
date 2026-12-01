import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database_providers.dart';
import 'settings_providers.dart';

/// Files in the Offline area and their real bytes, live.
typedef OfflineStats = ({int count, int bytes});

final offlineStatsProvider = StreamProvider.autoDispose<OfflineStats>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        'SELECT COUNT(*) AS c, COALESCE(SUM(bytes), 0) AS b FROM offline_files',
        readsFrom: {db.offlineFiles},
      )
      .watchSingle()
      .map((r) => (count: r.read<int>('c'), bytes: r.read<int>('b')));
});

/// How many songs the last plan wanted offline (the «M» of «N di M»); null: no plan yet.
class OfflineWanted extends Notifier<int?> {
  @override
  int? build() {
    ref.watch(settingsProvider.select((s) => s.offlineAuto)); // switching auto off (or on) drops the stale plan
    return null;
  }

  void set(int? v) => state = v;
}

final offlineWantedProvider = NotifierProvider<OfflineWanted, int?>(OfflineWanted.new);

/// Adds or removes a playlist mark (`p:<uuid>` / `s:<id>`) in the playlists kept Offline.
void toggleOfflineMark(WidgetRef ref, String mark) => ref.read(settingsProvider.notifier).update((s) {
  final l = [...s.offlinePlaylists];
  l.contains(mark) ? l.remove(mark) : l.add(mark);
  return s.copyWith(offlinePlaylists: l);
});

/// True while the Offline runner downloads a file: it shows as a line of the Activity centre.
class OfflineFetching extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

final offlineFetchingProvider = NotifierProvider<OfflineFetching, bool>(OfflineFetching.new);
