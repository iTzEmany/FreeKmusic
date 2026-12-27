/// v33: whatever writes a song's raw genre (scan, edit, enrichment, re-read, restore, sync), these mark its
/// computed genre stale; `GenrePickRepository.refresh` is the one place that computes it again.
const kGenreTriggers = [
  'CREATE TRIGGER IF NOT EXISTS genre_stale_track AFTER UPDATE OF genre, artist, album, album_key, user_edited '
      'ON tracks WHEN old.genre IS NOT new.genre OR old.artist IS NOT new.artist OR old.album IS NOT new.album '
      'OR old.album_key IS NOT new.album_key OR old.user_edited IS NOT new.user_edited '
      'BEGIN UPDATE genre_picks SET table_version = 0 WHERE track_id = new.id; END',
  'CREATE TRIGGER IF NOT EXISTS genre_stale_added AFTER INSERT ON track_genres '
      'BEGIN UPDATE genre_picks SET table_version = 0 WHERE track_id = new.track_id; END',
  'CREATE TRIGGER IF NOT EXISTS genre_stale_removed AFTER DELETE ON track_genres '
      'BEGIN UPDATE genre_picks SET table_version = 0 WHERE track_id = old.track_id; END',
  'CREATE TRIGGER IF NOT EXISTS genre_labels_gone AFTER DELETE ON tracks '
      "BEGIN DELETE FROM genre_labels WHERE scope_key = 't:' || old.id; END",
];
