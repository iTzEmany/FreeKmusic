import 'package:drift/drift.dart';

import '../../../core/clock.dart';
import 'library.dart';

/// Kinds of [SyncTombstones] rows (one place, so the repository and the merge agree).
abstract final class TombstoneKind {
  /// Key = `Playlists.uuid`.
  static const playlist = 'playlist';

  /// Key = the `albumKey` of the favourite album (same as [FavoriteCollections.key]).
  static const favoriteAlbum = 'favoriteAlbum';

  /// Key = the `Playlists.uuid` of the favourite playlist.
  static const favoritePlaylist = 'favoritePlaylist';

  /// A streamed track removed from the library (D-708); key = `<source>:<id>` (`TrackRef.streamKey`, `isStreamKey`).
  static const savedStream = 'savedStream';

  /// A streamed track whose heart was removed (D-708); same key as [savedStream].
  static const favoriteStream = 'favoriteStream';

  /// Local only ([kLocalTombstoneKinds]): a listen removed from the history here; key = its `playedAt` in ms.
  static const play = 'play';

  /// Local only: «Svuota cronologia» here, key [kPlaysClearedKey]; no listen up to its date comes in by sync.
  static const playsCleared = 'playsCleared';
}

/// The key of the one [TombstoneKind.playsCleared] row.
const kPlaysClearedKey = 'all';

/// Marks that filter what a sync brings here: never sent (not in [kTombstoneKinds]) and never pruned.
const kLocalTombstoneKinds = {TombstoneKind.play, TombstoneKind.playsCleared};

const kTombstoneKinds = {
  TombstoneKind.playlist,
  TombstoneKind.favoriteAlbum,
  TombstoneKind.favoritePlaylist,
  TombstoneKind.savedStream,
  TombstoneKind.favoriteStream,
};

/// A tombstone or item dated further ahead than this (a wrong clock) is not trusted (D-709).
const kTombstoneMaxFuture = Duration(minutes: 10);

/// What the user deleted, so that a sync between own devices can delete it there too (schema v24, D-668).
/// Pruned after [kTombstoneKeep]; no row of any other table is touched by it.
class SyncTombstones extends Table {
  TextColumn get kind => text()();
  TextColumn get key => text()();
  IntColumn get deletedAt => integer().clientDefault(nowMs)();

  @override
  Set<Column> get primaryKey => {kind, key};
}

/// Log of background jobs (the «Registro»).
@TableIndex(name: 'activity_log_at', columns: {#at})
@DataClassName('ActivityLogRow')
class ActivityLogRows extends Table {
  @override
  String get tableName => 'activity_log';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get at => integer()();
  TextColumn get kind => text()();
  TextColumn get name => text()();
  IntColumn get done => integer().withDefault(const Constant(0))();
  IntColumn get total => integer().withDefault(const Constant(0))();
  IntColumn get failed => integer().withDefault(const Constant(0))();
  TextColumn get detail => text().nullable()();
}

/// Files of the automatic Offline area (`<appSupportDir>/offline`, v27, D-802): one row per streamed track kept there.
@DataClassName('OfflineFile')
class OfflineFiles extends Table {
  @override
  String get tableName => 'offline_files';

  TextColumn get streamKey => text()();
  TextColumn get fileName => text()();
  IntColumn get bytes => integer()();

  /// Which list asked for it: 0 favourite, 1 daylist, 2 recent, 3 playlist.
  IntColumn get source => integer()();
  IntColumn get addedAt => integer()();

  @override
  Set<Column> get primaryKey => {streamKey};
}

/// What another device of mine holds (v28, D-796): the last inventory received at sync, a local cache never backed up
/// nor synced. One row per device.
@DataClassName('DeviceInventory')
class DeviceInventories extends Table {
  @override
  String get tableName => 'device_inventories';

  TextColumn get deviceId => text()();
  TextColumn get name => text()();
  IntColumn get updatedAt => integer()();
  IntColumn get total => integer()();

  @override
  Set<Column> get primaryKey => {deviceId};
}

/// The tracks of this library that the device [deviceId] also has (resolved here at sync); gone with the track.
@TableIndex(name: 'device_tracks_track', columns: {#trackId})
@DataClassName('DeviceTrack')
class DeviceTracks extends Table {
  @override
  String get tableName => 'device_tracks';

  TextColumn get deviceId => text()();
  IntColumn get trackId => integer().references(Tracks, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {deviceId, trackId};
}

