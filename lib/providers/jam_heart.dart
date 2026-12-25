import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import 'cache_for.dart';
import 'database_providers.dart';
import 'jam_media.dart';
import 'jam_providers.dart';
import 'share_hub.dart';

/// Our library row of the Jam item with that id, following the library; null when we have none.
final jamItemRowProvider = StreamProvider.autoDispose.family<Track?, int>((ref, id) async* {
  ref
    ..cacheFor(kFamilyCache)
    ..watch(jamProvider.select((s) => s.active));
  final item = ref.read(jamProvider).jam?.items.where((i) => i.id == id).firstOrNull;
  if (item == null) {
    yield null;
    return;
  }
  final ownId = ref.read(shareHubProvider.notifier).deviceId ?? '';
  // Only the row lookup: no host or guest side is needed.
  final media = JamMedia(() => ref, () => ownId, () => ref.read(jamProvider), () => null, () => null);
  final db = ref.read(databaseProvider);
  // Listening before the first lookup: a write in between is not missed.
  final updates = StreamIterator(db.tableUpdates(TableUpdateQuery.onTable(db.tracks)));
  ref.onDispose(updates.cancel);
  var next = updates.moveNext();
  yield await media.rowOf(item);
  while (await next) {
    next = updates.moveNext();
    yield await media.rowOf(item);
  }
});

/// Items whose heart is being written: a second tap meanwhile is dropped.
final jamHeartBusyProvider = Provider<Set<int>>((ref) => <int>{});
