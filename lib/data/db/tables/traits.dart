import 'package:drift/drift.dart';

import 'library.dart';

/// What is known about how a song sounds (v34, phase 281): three groups of columns, each with one writer.
@DataClassName('TrackTraitsRow')
class TrackTraitsTable extends Table {
  @override
  String get tableName => 'track_traits';

  IntColumn get trackId => integer().references(Tracks, #id, onDelete: KeyAction.cascade)();

  /// Measure (the measuring service only). [intensity] 0-100, raw.
  RealColumn get bpm => real().nullable()();
  RealColumn get intensity => real().nullable()();

  /// Size and mtime of the file that was measured: different from the track's = to measure again.
  IntColumn get measuredSize => integer().nullable()();
  IntColumn get measuredMtime => integer().nullable()();
  IntColumn get measureVersion => integer().nullable()();

  /// Null = measured.
  TextColumn get measureError => text().nullable()();

  /// Text (the language refresh only): ISO 639-1. [textVersion] 0 = to compute again, -1 = being computed.
  TextColumn get lang => text().nullable()();
  TextColumn get lang2 => text().nullable()();
  IntColumn get textVersion => integer().withDefault(const Constant(0))();

  /// By hand (the user's corrections, restore and sync only). [myLevel] 0-2, [myVoice] 0 instrumental, 1 sung.
  RealColumn get myBpm => real().nullable()();
  IntColumn get myLevel => integer().nullable()();
  IntColumn get myVoice => integer().nullable()();
  TextColumn get myLang => text().nullable()();
  TextColumn get myLang2 => text().nullable()();
  IntColumn get myUpdatedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {trackId};
}
