import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../../services/backup/track_resolver.dart';
import '../../services/backup/user_data.dart';
import '../db/app_database.dart';

/// Another device of mine as last seen at sync: what it holds, matched to this library (D-796).
typedef InventoryDevice = ({String deviceId, String name, int updatedAt, int total});

/// The local cache of what my other devices hold (`device_inventories`, `device_tracks`, v28): never backed up nor synced.
class DeviceInventoryRepository {
  DeviceInventoryRepository(this._db);

  final AppDatabase _db;

  /// Replaces what is known of [deviceId] in one transaction: [refs] are resolved here (a tie is none, as for «Continua
  /// qui»), the ones that match no track are dropped; [total] is how many distinct refs it sent (the
  /// client keeps at most [kMaxSyncItems], so a bigger library shows 20000). Returns the matches.
  Future<int> replace(String deviceId, String name, List<TrackRef> refs, TrackResolver resolver) {
    final ids = {for (final r in refs) ?resolver.resolve(r)};
    return _db.transaction(() async {
      await (_db.delete(_db.deviceTracks)..where((t) => t.deviceId.equals(deviceId))).go();
      await _db.into(_db.deviceInventories).insertOnConflictUpdate(
            DeviceInventoriesCompanion.insert(deviceId: deviceId, name: name, updatedAt: nowMs(), total: {for (final r in refs) jsonEncode(r.toJson())}.length),
          );
      await _db.batch((b) => b.insertAll(
            _db.deviceTracks,
            [for (final id in ids) DeviceTracksCompanion.insert(deviceId: deviceId, trackId: id)],
          ));
      return ids.length;
    });
  }

  /// Forgets [deviceId] (it was removed from the trusted list).
  Future<void> remove(String deviceId) => _db.transaction(() async {
        await (_db.delete(_db.deviceTracks)..where((t) => t.deviceId.equals(deviceId))).go();
        await (_db.delete(_db.deviceInventories)..where((t) => t.deviceId.equals(deviceId))).go();
      });

  /// The devices with an inventory, by name.
  Stream<List<InventoryDevice>> watchDevices() =>
      (_db.select(_db.deviceInventories)..orderBy([(t) => OrderingTerm.asc(t.name)])).watch().map((rows) => [
            for (final r in rows) (deviceId: r.deviceId, name: r.name, updatedAt: r.updatedAt, total: r.total),
          ]);
}
