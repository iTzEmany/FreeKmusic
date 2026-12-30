-- table tracks (tracks)
CREATE TABLE "tracks" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "path" TEXT NOT NULL UNIQUE, "folder_id" INTEGER NULL, "title" TEXT NOT NULL, "artist" TEXT NULL, "album_artist" TEXT NULL, "album" TEXT NULL, "album_key" TEXT NOT NULL, "track_number" INTEGER NULL, "disc_number" INTEGER NULL, "year" INTEGER NULL, "genre" TEXT NULL, "duration_ms" INTEGER NOT NULL DEFAULT 0, "format" TEXT NOT NULL, "sample_rate_hz" INTEGER NULL, "bit_depth" INTEGER NULL, "bitrate_kbps" INTEGER NULL, "channels" INTEGER NULL, "size_bytes" INTEGER NOT NULL, "mtime_ms" INTEGER NOT NULL, "has_cover" INTEGER NOT NULL DEFAULT 0 CHECK ("has_cover" IN (0, 1)), "cover_key" TEXT NULL, "is_favorite" INTEGER NOT NULL DEFAULT 0 CHECK ("is_favorite" IN (0, 1)), "lyrics_plain" TEXT NULL, "lyrics_synced" TEXT NULL, "curiosities" TEXT NULL, "enrich_status" INTEGER NOT NULL DEFAULT 0, "user_edited" INTEGER NOT NULL DEFAULT 0 CHECK ("user_edited" IN (0, 1)), "missing" INTEGER NOT NULL DEFAULT 0 CHECK ("missing" IN (0, 1)), "ignored" INTEGER NOT NULL DEFAULT 0 CHECK ("ignored" IN (0, 1)), "kind" INTEGER NOT NULL DEFAULT 0, "saved" INTEGER NOT NULL DEFAULT 0 CHECK ("saved" IN (0, 1)), "sha256" TEXT NULL, "added_at" INTEGER NOT NULL, "play_count" INTEGER NOT NULL DEFAULT 0, "replay_gain_db" REAL NULL, "resume_position_ms" INTEGER NULL, "last_played_at" INTEGER NULL, "isrc" TEXT NULL, "cover_source" INTEGER NOT NULL DEFAULT 0, "album_browse_id" TEXT NULL, "favorited_at" INTEGER NULL, "video_id" TEXT NULL, "hidden_by_folder" INTEGER NOT NULL DEFAULT 0 CHECK ("hidden_by_folder" IN (0, 1)), "exclude_from_stats" INTEGER NOT NULL DEFAULT 0 CHECK ("exclude_from_stats" IN (0, 1)), "exclude_from_stats_at" INTEGER NULL, "trim_start_ms" INTEGER NULL, "trim_end_ms" INTEGER NULL, "trim_updated_at" INTEGER NULL);

-- table folders (folders)
CREATE TABLE "folders" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "path" TEXT NOT NULL UNIQUE, "added_at" INTEGER NOT NULL, "label" TEXT NULL);

-- table playlists (playlists)
CREATE TABLE "playlists" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "created_at" INTEGER NOT NULL, "uuid" TEXT NULL, "updated_at" INTEGER NOT NULL DEFAULT 0, "cover_key" TEXT NULL);

-- table playlist_tracks (playlist_tracks)
CREATE TABLE "playlist_tracks" ("playlist_id" INTEGER NOT NULL REFERENCES playlists (id) ON DELETE CASCADE, "track_id" INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, PRIMARY KEY ("playlist_id", "track_id"));

-- table playlist_imports (playlist_imports)
CREATE TABLE "playlist_imports" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "playlist_id" INTEGER NOT NULL REFERENCES playlists (id) ON DELETE CASCADE, "source_name" TEXT NOT NULL, "created_at" INTEGER NOT NULL, "status" INTEGER NOT NULL DEFAULT 0, "source_kind" TEXT NOT NULL DEFAULT 'exportify', "folder_path" TEXT NULL, "number_files" INTEGER NOT NULL DEFAULT 0 CHECK ("number_files" IN (0, 1)), "link_only" INTEGER NOT NULL DEFAULT 0 CHECK ("link_only" IN (0, 1)), "plan_first" INTEGER NOT NULL DEFAULT 0 CHECK ("plan_first" IN (0, 1)), "fetch_covers" INTEGER NOT NULL DEFAULT 0 CHECK ("fetch_covers" IN (0, 1)));

-- table playlist_import_items (playlist_import_items)
CREATE TABLE "playlist_import_items" ("import_id" INTEGER NOT NULL REFERENCES playlist_imports (id) ON DELETE CASCADE, "row_index" INTEGER NOT NULL, "title" TEXT NOT NULL, "artists" TEXT NOT NULL, "album" TEXT NULL, "duration_ms" INTEGER NULL, "isrc" TEXT NULL, "year" INTEGER NULL, "status" INTEGER NOT NULL DEFAULT 0, "video_id" TEXT NULL, "candidates" TEXT NULL, "track_id" INTEGER NULL REFERENCES tracks (id) ON DELETE SET NULL, "score" REAL NULL, "note" TEXT NULL, "location" TEXT NULL, PRIMARY KEY ("import_id", "row_index"));

-- table plays (plays)
CREATE TABLE "plays" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "track_id" INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE, "played_at" INTEGER NOT NULL, "ms_played" INTEGER NOT NULL DEFAULT 0, "context" INTEGER NULL, "context_name" TEXT NULL, "context_uuid" TEXT NULL);

-- table smart_playlists (smart_playlists)
CREATE TABLE "smart_playlists" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "rules" TEXT NOT NULL, "sort" TEXT NULL, "limit_count" INTEGER NULL, "created_at" INTEGER NOT NULL);

-- table podcasts (podcasts)
CREATE TABLE "podcasts" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "feed_url" TEXT NOT NULL UNIQUE, "title" TEXT NOT NULL, "author" TEXT NULL, "image_url" TEXT NULL, "cover_key" TEXT NULL, "language" TEXT NULL, "last_checked_at" INTEGER NULL, "auto_delete_days" INTEGER NULL, "added_at" INTEGER NOT NULL, "source" INTEGER NOT NULL DEFAULT 0, "source_id" TEXT NULL, "followed" INTEGER NOT NULL DEFAULT 1 CHECK ("followed" IN (0, 1)));

-- table podcast_episodes (podcast_episodes)
CREATE TABLE "podcast_episodes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "podcast_id" INTEGER NOT NULL REFERENCES podcasts (id) ON DELETE CASCADE, "guid" TEXT NOT NULL, "title" TEXT NOT NULL, "published_at" INTEGER NULL, "duration_ms" INTEGER NULL, "audio_url" TEXT NOT NULL, "mime_type" TEXT NULL, "size_bytes" INTEGER NULL, "description" TEXT NULL, "link" TEXT NULL, "track_id" INTEGER NULL REFERENCES tracks (id) ON DELETE SET NULL, "played" INTEGER NOT NULL DEFAULT 0 CHECK ("played" IN (0, 1)), "played_at" INTEGER NULL, UNIQUE ("podcast_id", "guid"));

-- table artist_infos (artist_infos)
CREATE TABLE "artist_infos" ("artist_key" TEXT NOT NULL, "body" TEXT NOT NULL, "source_url" TEXT NOT NULL, "lang" TEXT NOT NULL, "fetched_at" INTEGER NOT NULL, PRIMARY KEY ("artist_key"));

-- table radio_stations (radio_stations)
CREATE TABLE "radio_stations" ("station_id" TEXT NOT NULL, "name" TEXT NOT NULL, "stream_url" TEXT NOT NULL, "homepage" TEXT NOT NULL DEFAULT '', "favicon_url" TEXT NOT NULL DEFAULT '', "country_code" TEXT NOT NULL DEFAULT '', "state" TEXT NOT NULL DEFAULT '', "tags" TEXT NOT NULL DEFAULT '', "codec" TEXT NOT NULL DEFAULT '', "bitrate" INTEGER NOT NULL DEFAULT 0, "hls" INTEGER NOT NULL DEFAULT 0 CHECK ("hls" IN (0, 1)), "position" INTEGER NOT NULL, "added_at" INTEGER NOT NULL, "last_played_at" INTEGER NULL, "last_ok_at" INTEGER NULL, "unreachable" INTEGER NOT NULL DEFAULT 0 CHECK ("unreachable" IN (0, 1)), PRIMARY KEY ("station_id"));

-- table followed_artists (followed_artists)
CREATE TABLE "followed_artists" ("ytm_id" TEXT NOT NULL, "name" TEXT NOT NULL, "thumb_url" TEXT NULL, "origin" INTEGER NOT NULL DEFAULT 0, "excluded" INTEGER NOT NULL DEFAULT 0 CHECK ("excluded" IN (0, 1)), "muted" INTEGER NOT NULL DEFAULT 0 CHECK ("muted" IN (0, 1)), "followed_at" INTEGER NOT NULL, "last_checked_at" INTEGER NULL, "last_error" TEXT NULL, "checks_failed" INTEGER NOT NULL DEFAULT 0, PRIMARY KEY ("ytm_id"));

-- table artist_releases (artist_releases)
CREATE TABLE "artist_releases" ("browse_id" TEXT NOT NULL, "artist_id" TEXT NOT NULL REFERENCES followed_artists (ytm_id) ON DELETE CASCADE, "title" TEXT NOT NULL, "kind" INTEGER NOT NULL, "year" INTEGER NULL, "thumb_url" TEXT NULL, "first_seen_at" INTEGER NOT NULL, "is_new" INTEGER NOT NULL DEFAULT 0 CHECK ("is_new" IN (0, 1)), "opened_at" INTEGER NULL, "group_key" TEXT NOT NULL, PRIMARY KEY ("browse_id"));

-- table artist_lookups (artist_lookups)
CREATE TABLE "artist_lookups" ("artist_key" TEXT NOT NULL, "name" TEXT NOT NULL, "status" INTEGER NOT NULL, "ytm_id" TEXT NULL, "ytm_name" TEXT NULL, "thumb_url" TEXT NULL, "checked_at" INTEGER NOT NULL, PRIMARY KEY ("artist_key"));

-- table track_credits (track_credits)
CREATE TABLE "track_credits" ("track_id" INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE, "name" TEXT NOT NULL, "name_key" TEXT NOT NULL, "role" TEXT NOT NULL, "source" TEXT NOT NULL, PRIMARY KEY ("track_id", "name_key", "role"));

-- table track_enrich (track_enrich)
CREATE TABLE "track_enrich" ("track_id" INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE, "details" TEXT NULL, "deezer_id" INTEGER NULL, "mbid" TEXT NULL, "meta_none_at" INTEGER NULL, "lyrics_none_at" INTEGER NULL, "synced_none_at" INTEGER NULL, "curio_none_at" INTEGER NULL, "credits_none_at" INTEGER NULL, "lyrics_by_user" INTEGER NOT NULL DEFAULT 0 CHECK ("lyrics_by_user" IN (0, 1)), "instrumental" INTEGER NULL CHECK ("instrumental" IN (0, 1)), PRIMARY KEY ("track_id"));

-- table activity_log (activity_log)
CREATE TABLE "activity_log" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "at" INTEGER NOT NULL, "kind" TEXT NOT NULL, "name" TEXT NOT NULL, "done" INTEGER NOT NULL DEFAULT 0, "total" INTEGER NOT NULL DEFAULT 0, "failed" INTEGER NOT NULL DEFAULT 0, "detail" TEXT NULL);

-- table track_genres (track_genres)
CREATE TABLE "track_genres" ("track_id" INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE, "genre" TEXT NOT NULL COLLATE NOCASE, "position" INTEGER NOT NULL, PRIMARY KEY ("track_id", "position"));

-- table artist_countries (artist_countries)
CREATE TABLE "artist_countries" ("artist_key" TEXT NOT NULL, "country" TEXT NULL, "source" TEXT NULL, "checked_at" INTEGER NOT NULL, PRIMARY KEY ("artist_key"));

-- table artist_aliases (artist_aliases)
CREATE TABLE "artist_aliases" ("alias_id" TEXT NOT NULL, "main_id" TEXT NOT NULL, "created_at" INTEGER NOT NULL, PRIMARY KEY ("alias_id"));

-- table artist_not_same (artist_not_same)
CREATE TABLE "artist_not_same" ("a" TEXT NOT NULL, "b" TEXT NOT NULL, "created_at" INTEGER NOT NULL, PRIMARY KEY ("a", "b"), CHECK (a < b));

-- table favorite_collections (favorite_collections)
CREATE TABLE "favorite_collections" ("kind" TEXT NOT NULL, "key" TEXT NOT NULL, "added_at" INTEGER NOT NULL, PRIMARY KEY ("kind", "key"));

-- table sync_tombstones (sync_tombstones)
CREATE TABLE "sync_tombstones" ("kind" TEXT NOT NULL, "key" TEXT NOT NULL, "deleted_at" INTEGER NOT NULL, PRIMARY KEY ("kind", "key"));

-- table offline_files (offline_files)
CREATE TABLE "offline_files" ("stream_key" TEXT NOT NULL, "file_name" TEXT NOT NULL, "bytes" INTEGER NOT NULL, "source" INTEGER NOT NULL, "added_at" INTEGER NOT NULL, PRIMARY KEY ("stream_key"));

-- table device_inventories (device_inventories)
CREATE TABLE "device_inventories" ("device_id" TEXT NOT NULL, "name" TEXT NOT NULL, "updated_at" INTEGER NOT NULL, "total" INTEGER NOT NULL, PRIMARY KEY ("device_id"));

-- table device_tracks (device_tracks)
CREATE TABLE "device_tracks" ("device_id" TEXT NOT NULL, "track_id" INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE, PRIMARY KEY ("device_id", "track_id"));

-- table track_user_marks (track_user_marks)
CREATE TABLE "track_user_marks" ("track_id" INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE, "romanization" TEXT NULL, "lyrics_hand_written" INTEGER NOT NULL DEFAULT 0 CHECK ("lyrics_hand_written" IN (0, 1)), "lyrics_unsynced" INTEGER NOT NULL DEFAULT 0 CHECK ("lyrics_unsynced" IN (0, 1)), "review_dismissed" INTEGER NOT NULL DEFAULT 0 CHECK ("review_dismissed" IN (0, 1)), "review_checked" INTEGER NOT NULL DEFAULT 0 CHECK ("review_checked" IN (0, 1)), PRIMARY KEY ("track_id"));

-- table not_duplicate_pairs (not_duplicate_pairs)
CREATE TABLE "not_duplicate_pairs" ("track_a" INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE, "track_b" INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE, PRIMARY KEY ("track_a", "track_b"), CHECK (track_a < track_b));

-- index tracks_album_key (tracks)
CREATE INDEX tracks_album_key ON tracks (album_key);

-- index tracks_artist (tracks)
CREATE INDEX tracks_artist ON tracks (artist);

-- index tracks_favorite (tracks)
CREATE INDEX tracks_favorite ON tracks (is_favorite);

-- index tracks_isrc (tracks)
CREATE INDEX tracks_isrc ON tracks (isrc);

-- index tracks_kind (tracks)
CREATE INDEX tracks_kind ON tracks (kind);

-- index tracks_missing (tracks)
CREATE INDEX tracks_missing ON tracks (missing);

-- index tracks_title (tracks)
CREATE INDEX tracks_title ON tracks (title);

-- index playlists_uuid (playlists)
CREATE UNIQUE INDEX playlists_uuid ON playlists (uuid);

-- index playlist_tracks_track (playlist_tracks)
CREATE INDEX playlist_tracks_track ON playlist_tracks (track_id);

-- index playlist_import_items_track (playlist_import_items)
CREATE INDEX playlist_import_items_track ON playlist_import_items (track_id);

-- index plays_track (plays)
CREATE INDEX plays_track ON plays (track_id, played_at, ms_played);

-- index plays_at (plays)
CREATE INDEX plays_at ON plays (played_at);

-- index podcast_episodes_podcast (podcast_episodes)
CREATE INDEX podcast_episodes_podcast ON podcast_episodes (podcast_id, published_at);

-- index podcast_episodes_track (podcast_episodes)
CREATE INDEX podcast_episodes_track ON podcast_episodes (track_id);

-- index track_credits_name_key (track_credits)
CREATE INDEX track_credits_name_key ON track_credits (name_key);

-- index activity_log_at (activity_log)
CREATE INDEX activity_log_at ON activity_log (at);

-- index track_genres_genre (track_genres)
CREATE INDEX track_genres_genre ON track_genres (genre);

-- index device_tracks_track (device_tracks)
CREATE INDEX device_tracks_track ON device_tracks (track_id);

-- index not_duplicate_pairs_b (not_duplicate_pairs)
CREATE INDEX not_duplicate_pairs_b ON not_duplicate_pairs (track_b);

-- table genre_picks (genre_picks)
CREATE TABLE "genre_picks" ("track_id" INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE, "genre" TEXT NULL, "style" TEXT NULL, "shown_genre" TEXT NULL, "shown_style" TEXT NULL, "source" INTEGER NOT NULL, "table_version" INTEGER NOT NULL, "artist_key" TEXT NOT NULL, PRIMARY KEY ("track_id"));

-- table genre_labels (genre_labels)
CREATE TABLE "genre_labels" ("scope_key" TEXT NOT NULL, "source" INTEGER NOT NULL, "label" TEXT NOT NULL, "weight" INTEGER NOT NULL, PRIMARY KEY ("scope_key", "source", "label"));

-- table genre_rules (genre_rules)
CREATE TABLE "genre_rules" ("id" TEXT NOT NULL, "name" TEXT NULL, "merged_into" TEXT NULL, PRIMARY KEY ("id"));

-- index genre_picks_shown (genre_picks)
CREATE INDEX genre_picks_shown ON genre_picks (shown_genre, shown_style);

-- index genre_picks_artist (genre_picks)
CREATE INDEX genre_picks_artist ON genre_picks (artist_key);

-- index genre_picks_version (genre_picks)
CREATE INDEX genre_picks_version ON genre_picks (table_version);

-- trigger genre_stale_track (tracks)
CREATE TRIGGER genre_stale_track AFTER UPDATE OF genre, artist, album, album_key, user_edited ON tracks WHEN old.genre IS NOT new.genre OR old.artist IS NOT new.artist OR old.album IS NOT new.album OR old.album_key IS NOT new.album_key OR old.user_edited IS NOT new.user_edited BEGIN UPDATE genre_picks SET table_version = 0 WHERE track_id = new.id; END;

-- trigger genre_follow_album (tracks)
CREATE TRIGGER genre_follow_album AFTER UPDATE OF album_key ON tracks WHEN old.album_key IS NOT new.album_key BEGIN INSERT OR IGNORE INTO genre_labels (scope_key, source, label, weight) SELECT 'al:' || new.album_key, g.source, g.label, g.weight FROM genre_labels g WHERE g.scope_key = 'al:' || old.album_key AND old.album IS new.album AND old.artist IS new.artist AND NOT EXISTS (SELECT 1 FROM genre_labels n WHERE n.scope_key = 'al:' || new.album_key AND n.source = g.source); DELETE FROM genre_labels WHERE scope_key = 't:' || new.id AND label = '' AND (source = 0 OR old.album IS NOT new.album); END;

-- trigger genre_stale_added (track_genres)
CREATE TRIGGER genre_stale_added AFTER INSERT ON track_genres BEGIN UPDATE genre_picks SET table_version = 0 WHERE track_id = new.track_id; END;

-- trigger genre_stale_removed (track_genres)
CREATE TRIGGER genre_stale_removed AFTER DELETE ON track_genres BEGIN UPDATE genre_picks SET table_version = 0 WHERE track_id = old.track_id; END;

-- trigger genre_labels_gone (tracks)
CREATE TRIGGER genre_labels_gone AFTER DELETE ON tracks BEGIN DELETE FROM genre_labels WHERE scope_key = 't:' || old.id; END;

-- table track_traits (track_traits)
CREATE TABLE "track_traits" ("track_id" INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE, "bpm" REAL NULL, "intensity" REAL NULL, "measured_size" INTEGER NULL, "measured_mtime" INTEGER NULL, "measure_version" INTEGER NULL, "measure_error" TEXT NULL, "lang" TEXT NULL, "lang2" TEXT NULL, "text_version" INTEGER NOT NULL DEFAULT 0, "my_bpm" REAL NULL, "my_level" INTEGER NULL, "my_voice" INTEGER NULL, "my_lang" TEXT NULL, "my_lang2" TEXT NULL, "my_updated_at" INTEGER NULL, PRIMARY KEY ("track_id"));

-- trigger traits_stale_text (tracks)
CREATE TRIGGER traits_stale_text AFTER UPDATE OF lyrics_plain, lyrics_synced ON tracks WHEN old.lyrics_plain IS NOT new.lyrics_plain OR old.lyrics_synced IS NOT new.lyrics_synced BEGIN UPDATE track_traits SET text_version = 0 WHERE track_id = new.id; END;

