import 'package:drift/drift.dart';

import '../../../core/clock.dart';
import 'library.dart';

/// A podcast the user subscribed to by its RSS address.
class Podcasts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get feedUrl => text().unique()();
  TextColumn get title => text()();
  TextColumn get author => text().nullable()();

  /// Where the cover comes from (the feed's image).
  TextColumn get imageUrl => text().nullable()();

  /// File name inside the covers folder, once downloaded.
  TextColumn get coverKey => text().nullable()();
  TextColumn get language => text().nullable()();

  /// Epoch ms of the last successful refresh; null = never.
  IntColumn get lastCheckedAt => integer().nullable()();

  /// Delete played episodes after this many days; null = never.
  IntColumn get autoDeleteDays => integer().nullable()();
  IntColumn get addedAt => integer()();

  /// Where the episodes come from: 0 = RSS feed, 1 = YouTube Music show (D-404).
  IntColumn get source => integer().withDefault(const Constant(0))();

  /// The show's own id on its source (`MPSPP…` for YouTube Music); null for RSS.
  TextColumn get sourceId => text().nullable()();

  /// false = only listened to (not in the list, no refresh); true = subscribed (D-435).
  BoolColumn get followed => boolean().withDefault(const Constant(true))();
}

/// One episode of a feed. Downloaded ones also have a `tracks` row (kind 1),
/// linked by [trackId]; the others are only listed.
@TableIndex(
  name: 'podcast_episodes_podcast',
  columns: {#podcastId, #publishedAt},
)
// v29 (F-305): the ON DELETE SET NULL from tracks looks episodes up by track.
@TableIndex(name: 'podcast_episodes_track', columns: {#trackId})
class PodcastEpisodes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get podcastId =>
      integer().references(Podcasts, #id, onDelete: KeyAction.cascade)();
  TextColumn get guid => text()();
  TextColumn get title => text()();
  IntColumn get publishedAt => integer().nullable()();
  IntColumn get durationMs => integer().nullable()();
  TextColumn get audioUrl => text()();
  TextColumn get mimeType => text().nullable()();
  IntColumn get sizeBytes => integer().nullable()();
  TextColumn get description => text().nullable()();

  /// The episode's web page (`<link>` of the feed item), for sharing; null when the feed has none.
  TextColumn get link => text().nullable()();
  IntColumn get trackId => integer().nullable().references(
    Tracks,
    #id,
    onDelete: KeyAction.setNull,
  )();
  BoolColumn get played => boolean().withDefault(const Constant(false))();
  IntColumn get playedAt => integer().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {podcastId, guid},
  ];
}

/// «Le mie radio»: the stations the user saved, with the address they had when
/// saved, so they play even when Radio Browser is down. [stationId] is the
/// `stationuuid`, or `manual:<uuid>` for an address typed in by hand.
@DataClassName('SavedRadio')
class RadioStations extends Table {
  TextColumn get stationId => text()();
  TextColumn get name => text()();
  TextColumn get streamUrl => text()();
  TextColumn get homepage => text().withDefault(const Constant(''))();
  TextColumn get faviconUrl => text().withDefault(const Constant(''))();
  TextColumn get countryCode => text().withDefault(const Constant(''))();
  TextColumn get state => text().withDefault(const Constant(''))();

  /// Comma-separated.
  TextColumn get tags => text().withDefault(const Constant(''))();
  TextColumn get codec => text().withDefault(const Constant(''))();
  IntColumn get bitrate => integer().withDefault(const Constant(0))();
  BoolColumn get hls => boolean().withDefault(const Constant(false))();

  /// The order the user chose (0 = first).
  IntColumn get position => integer()();
  IntColumn get addedAt => integer().clientDefault(nowMs)();
  IntColumn get lastPlayedAt => integer().nullable()();

  /// The last refresh that found the station working.
  IntColumn get lastOkAt => integer().nullable()();

  /// The last refresh did not find the station, or found it broken. Shown as
  /// «non risponde»; the row is never deleted for it.
  BoolColumn get unreachable => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {stationId};
}

