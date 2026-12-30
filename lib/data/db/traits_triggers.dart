/// v34: whatever writes a song's lyrics marks its languages stale; `TrackTraitsRepository.staleTexts` finds them.
const kTraitsTriggers = [
  'CREATE TRIGGER IF NOT EXISTS traits_stale_text AFTER UPDATE OF lyrics_plain, lyrics_synced ON tracks '
      'WHEN old.lyrics_plain IS NOT new.lyrics_plain OR old.lyrics_synced IS NOT new.lyrics_synced '
      'BEGIN UPDATE track_traits SET text_version = 0 WHERE track_id = new.id; END',
];
