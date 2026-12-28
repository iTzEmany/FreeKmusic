import 'package:drift/drift.dart';

import 'library.dart';

/// Genre and style computed for a song (v33, phase 273), from `core/genres`; `tracks.genre` stays as it was.
/// A trigger sets [tableVersion] to 0 when something it was computed from changes.
@DataClassName('GenrePickRow')
@TableIndex(name: 'genre_picks_shown', columns: {#shownGenre, #shownStyle})
@TableIndex(name: 'genre_picks_artist', columns: {#artistKey})
@TableIndex(name: 'genre_picks_version', columns: {#tableVersion})
class GenrePicks extends Table {
  IntColumn get trackId => integer().references(Tracks, #id, onDelete: KeyAction.cascade)();

  /// Before the user's merges; ids of `genre_table.dart`. Null = no genre.
  TextColumn get genre => text().nullable()();
  TextColumn get style => text().nullable()();

  /// After the merges: what the app shows and counts.
  TextColumn get shownGenre => text().nullable()();
  TextColumn get shownStyle => text().nullable()();

  /// 0 the file · 1 an online source · 2 chosen by hand (never recomputed).
  IntColumn get source => integer()();
  IntColumn get tableVersion => integer()();
  TextColumn get artistKey => text()();

  @override
  Set<Column> get primaryKey => {trackId};
}

/// Raw online labels, kept so that everything can be computed again without network.
/// [scopeKey]: `t:<track id>`, `al:<album_key>` or `ar:<artist key>`.
@DataClassName('GenreLabelRow')
class GenreLabels extends Table {
  TextColumn get scopeKey => text()();

  /// `GenreSource.index`.
  IntColumn get source => integer()();
  TextColumn get label => text()();
  IntColumn get weight => integer()();

  @override
  Set<Column> get primaryKey => {scopeKey, source, label};
}

/// The user's renames and merges of genres and styles, by id.
class GenreRules extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().nullable()();
  TextColumn get mergedInto => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
