/// v33: whatever writes a song's raw genre (scan, edit, enrichment, re-read, restore, sync), these mark its
/// computed genre stale; `GenrePickRepository.refresh` is the one place that computes it again.
const kGenreTriggers = [
  'CREATE TRIGGER IF NOT EXISTS genre_stale_track AFTER UPDATE OF genre, artist, album, album_key, user_edited '
      'ON tracks WHEN old.genre IS NOT new.genre OR old.artist IS NOT new.artist OR old.album IS NOT new.album '
      'OR old.album_key IS NOT new.album_key OR old.user_edited IS NOT new.user_edited '
      'BEGIN UPDATE genre_picks SET table_version = 0 WHERE track_id = new.id; END',
  // Labels follow the song to a new album key (album artist edit, download, «Libera spazio», rescan): the same
  // album by the same artist takes them along, and the genre part runs again, asking only what is not there.
  'CREATE TRIGGER IF NOT EXISTS genre_follow_album AFTER UPDATE OF album_key ON tracks '
      'WHEN old.album_key IS NOT new.album_key BEGIN '
      'INSERT OR IGNORE INTO genre_labels (scope_key, source, label, weight) '
      "SELECT 'al:' || new.album_key, g.source, g.label, g.weight FROM genre_labels g "
      "WHERE g.scope_key = 'al:' || old.album_key AND old.album IS new.album AND old.artist IS new.artist "
      "AND NOT EXISTS (SELECT 1 FROM genre_labels n WHERE n.scope_key = 'al:' || new.album_key AND n.source = g.source); "
      "DELETE FROM genre_labels WHERE scope_key = 't:' || new.id AND label = '' "
      'AND (source = 0 OR old.album IS NOT new.album); END',
  'CREATE TRIGGER IF NOT EXISTS genre_stale_added AFTER INSERT ON track_genres '
      'BEGIN UPDATE genre_picks SET table_version = 0 WHERE track_id = new.track_id; END',
  'CREATE TRIGGER IF NOT EXISTS genre_stale_removed AFTER DELETE ON track_genres '
      'BEGIN UPDATE genre_picks SET table_version = 0 WHERE track_id = old.track_id; END',
  'CREATE TRIGGER IF NOT EXISTS genre_labels_gone AFTER DELETE ON tracks '
      "BEGIN DELETE FROM genre_labels WHERE scope_key = 't:' || old.id; END",
];
