// Throwaway generator (task 181.5): a real v1.9.0 backup zip (DB v28 + prefs with id-bound keys + user_data.json), test data only.
// Run: GEN_OUT=<dir> flutter test tool/gen_181_backup_test.dart
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('gen', () async {
    final out = Directory(Platform.environment['GEN_OUT']!)..createSync(recursive: true);
    final db = AppDatabase(NativeDatabase.memory());
    final cols = <String, Set<String>>{};
    for (final t in await db.customSelect("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'").get()) {
      final n = t.read<String>('name');
      cols[n] = {for (final c in await db.customSelect("PRAGMA table_info('$n')").get()) c.read<String>('name')};
    }
    Future<void> ins(String table, Map<String, Object?> row) async {
      final have = cols[table];
      if (have == null) return;
      final r = {for (final e in row.entries) if (have.contains(e.key)) e.key: e.value};
      await db.customStatement('INSERT INTO $table (${r.keys.join(',')}) VALUES (${List.filled(r.length, '?').join(',')})', r.values.toList());
    }

    Map<String, Object?> track(int id, String path, String title, Map<String, Object?> extra) => {
          'id': id, 'path': path, 'title': title, 'album_key': 'k$id', 'format': 'mp3',
          'size_bytes': 1000 + id, 'mtime_ms': 1700000000000 + id, 'added_at': 1700000000000 + id,
          ...extra,
        };
    await ins('folders', {'id': 1, 'path': '/music/a', 'added_at': 1700000000000, 'label': 'Rock'});
    await ins('folders', {'id': 2, 'path': '/music/b', 'added_at': 1700000000001});
    final tr = [
      track(1, '/music/a/one.mp3', 'One', {'folder_id': 1, 'artist': 'Band A', 'album': 'First', 'album_key': 'band a|first', 'track_number': 1, 'disc_number': 1, 'year': 2001, 'genre': 'Rock', 'duration_ms': 200000, 'has_cover': 1, 'cover_key': 'ck1', 'lyrics_plain': 'la la', 'enrich_status': 1, 'play_count': 3, 'replay_gain_db': -6.5, 'resume_position_ms': 1500, 'last_played_at': 1700000100000, 'isrc': 'ZZ0000000001', 'cover_source': 1}),
      track(2, '/music/a/two.mp3', 'Due èà', {'folder_id': 1, 'artist': 'Band A', 'album': 'First', 'album_key': 'band a|first', 'track_number': 2, 'disc_number': 2, 'year': 2001, 'is_favorite': 1, 'favorited_at': 1700000200000, 'video_id': 'vid00000001', 'album_browse_id': 'MPREb_x', 'lyrics_synced': '[00:01.00]la', 'user_edited': 1}),
      track(3, '/music/b/three.flac', 'Three', {'folder_id': 2, 'artist': 'Band B', 'album_artist': 'Various', 'format': 'flac', 'sample_rate_hz': 44100, 'bit_depth': 16, 'bitrate_kbps': 900, 'channels': 2, 'missing': 1, 'enrich_status': 2}),
      track(4, '/music/b/four.mp3', 'Four', {'folder_id': 2, 'ignored': 1}),
      track(5, 'stream:SHADOW00001', 'Shadow', {'kind': 2, 'saved': 0, 'size_bytes': 0, 'mtime_ms': 0, 'artist': 'Band C', 'album_key': 'stream|c', 'video_id': 'SHADOW00001'}),
      track(6, 'stream:SAVED000001', 'Saved stream', {'kind': 2, 'saved': 1, 'size_bytes': 0, 'mtime_ms': 0, 'artist': 'Band C', 'album_key': 'stream|c', 'is_favorite': 1, 'favorited_at': 1700000300000}),
      track(7, 'podcast:ep1', 'Episode 1', {'kind': 1, 'size_bytes': 0, 'mtime_ms': 0}),
    ];
    for (final t in tr) {
      await ins('tracks', t);
    }
    await ins('playlists', {'id': 1, 'name': 'Mine', 'created_at': 1700000000000, 'uuid': '00000000-0000-4000-8000-000000000001', 'updated_at': 1700000500000, 'cover_key': 'pc1'});
    await ins('playlists', {'id': 2, 'name': 'Empty', 'created_at': 1700000000100, 'uuid': '00000000-0000-4000-8000-000000000002', 'updated_at': 1700000000100});
    for (final p in [[1, 1, 0], [1, 2, 1], [1, 5, 2]]) {
      await ins('playlist_tracks', {'playlist_id': p[0], 'track_id': p[1], 'position': p[2]});
    }
    await ins('playlist_imports', {'id': 1, 'playlist_id': 1, 'source_name': 'Mix', 'created_at': 1700000000000, 'status': 2, 'source_kind': 'exportify', 'folder_path': '/music/a', 'number_files': 1, 'link_only': 0, 'plan_first': 1, 'fetch_covers': 1});
    await ins('playlist_import_items', {'import_id': 1, 'row_index': 0, 'title': 'One', 'artists': 'Band A', 'album': 'First', 'duration_ms': 200000, 'isrc': 'ZZ0000000001', 'year': 2001, 'status': 2, 'video_id': 'vid00000002', 'candidates': '[]', 'track_id': 1, 'score': 0.9, 'note': 'ok', 'location': '/music/a'});
    await ins('playlist_import_items', {'import_id': 1, 'row_index': 1, 'title': 'Lost', 'artists': 'Nobody', 'status': 0});
    await ins('plays', {'id': 1, 'track_id': 1, 'played_at': 1700000100000, 'ms_played': 200000, 'context': 1, 'context_name': 'Mine'});
    await ins('plays', {'id': 2, 'track_id': 2, 'played_at': 1700000150000, 'ms_played': 5000});
    await ins('smart_playlists', {'id': 1, 'name': 'Rocky', 'rules': '{"all":[]}', 'sort': 'title', 'limit_count': 50, 'created_at': 1700000000000});
    await ins('user_tags', {'id': 1, 'name': 'Chill', 'color': 255});
    await ins('track_tags', {'track_id': 1, 'tag_id': 1});
    await ins('podcasts', {'id': 1, 'feed_url': 'https://example.invalid/feed.xml', 'title': 'Pod', 'author': 'Auth', 'image_url': 'https://example.invalid/i.jpg', 'cover_key': 'pk1', 'language': 'it', 'last_checked_at': 1700000000000, 'auto_delete_days': 30, 'added_at': 1700000000000, 'source': 0, 'followed': 1});
    await ins('podcasts', {'id': 2, 'feed_url': 'ytm:PL000', 'title': 'Unfollowed', 'added_at': 1700000000001, 'source': 1, 'source_id': 'PL000', 'followed': 0});
    await ins('podcast_episodes', {'id': 1, 'podcast_id': 1, 'guid': 'g1', 'title': 'Episode 1', 'published_at': 1700000000000, 'duration_ms': 1800000, 'audio_url': 'https://example.invalid/e1.mp3', 'mime_type': 'audio/mpeg', 'size_bytes': 123456, 'description': 'd', 'link': 'https://example.invalid/e1', 'track_id': 7, 'played': 1, 'played_at': 1700000400000});
    await ins('podcast_episodes', {'id': 2, 'podcast_id': 1, 'guid': 'g2', 'title': 'Episode 2', 'audio_url': 'https://example.invalid/e2.mp3'});
    await ins('artist_infos', {'artist_key': 'band a', 'body': 'bio', 'source_url': 'https://example.invalid/w', 'lang': 'it', 'fetched_at': 1700000000000});
    await ins('radio_stations', {'station_id': 'r1', 'name': 'Radio One', 'stream_url': 'https://example.invalid/s', 'homepage': 'h', 'tags': 'pop', 'codec': 'mp3', 'bitrate': 128, 'hls': 0, 'position': 0, 'added_at': 1700000000000, 'last_played_at': 1700000000500, 'last_ok_at': 1700000000500, 'unreachable': 0});
    await ins('followed_artists', {'ytm_id': 'UC1', 'name': 'Band A', 'thumb_url': 'https://example.invalid/t', 'origin': 1, 'excluded': 0, 'muted': 1, 'followed_at': 1700000000000, 'last_checked_at': 1700000000000, 'last_error': 'x', 'checks_failed': 2});
    await ins('artist_releases', {'browse_id': 'MPREb_1', 'artist_id': 'UC1', 'title': 'First', 'kind': 0, 'year': 2001, 'thumb_url': 't', 'first_seen_at': 1700000000000, 'is_new': 1, 'opened_at': 1700000001000, 'group_key': 'g'});
    await ins('artist_lookups', {'artist_key': 'band a', 'name': 'Band A', 'status': 1, 'ytm_id': 'UC1', 'ytm_name': 'Band A', 'thumb_url': 't', 'checked_at': 1700000000000});
    await ins('track_credits', {'track_id': 1, 'name': 'Prod', 'name_key': 'prod', 'role': 'producer', 'source': 'mb'});
    await ins('track_enrich', {'track_id': 1, 'details': '{}', 'deezer_id': 42, 'mbid': 'mbid-1', 'meta_none_at': 1700000000000, 'lyrics_none_at': 1, 'synced_none_at': 2, 'curio_none_at': 3, 'credits_none_at': 4, 'lyrics_by_user': 1, 'instrumental': 0});
    await ins('track_enrich', {'track_id': 3, 'meta_none_at': 1700000000000});
    await ins('activity_log', {'id': 1, 'at': 1700000000000, 'kind': 'import', 'name': 'Mix', 'done': 1, 'total': 2, 'failed': 1, 'detail': 'one failed'});
    await ins('track_genres', {'track_id': 1, 'genre': 'Rock', 'position': 0});
    await ins('track_genres', {'track_id': 1, 'genre': 'Pop', 'position': 1});
    await ins('artist_countries', {'artist_key': 'band a', 'country': 'IT', 'source': 'mb', 'checked_at': 1700000000000});
    await ins('artist_aliases', {'alias_id': 'band a', 'main_id': 'band-a', 'created_at': 1700000000000});
    await ins('artist_not_same', {'a': 'x', 'b': 'y', 'created_at': 1700000000000});
    await ins('favorite_collections', {'kind': 'album', 'key': 'band a|first', 'added_at': 1700000000000});
    await ins('sync_tombstones', {'kind': 'playlist', 'key': '00000000-0000-4000-8000-0000000000ff', 'deleted_at': 1700000600000});
    await ins('sync_tombstones', {'kind': 'savedStream', 'key': 'GONE0000001', 'deleted_at': 1700000700000});
    await ins('offline_files', {'stream_key': 'SAVED000001', 'file_name': 'abc.opus', 'bytes': 4096, 'source': 1, 'added_at': 1700000000000});
    await ins('device_inventories', {'device_id': 'dev-0001', 'name': 'Other phone', 'updated_at': 1700000000000, 'total': 2});
    await ins('device_tracks', {'device_id': 'dev-0001', 'track_id': 1});
    await ins('device_tracks', {'device_id': 'dev-0001', 'track_id': 2});


    SharedPreferences.setMockInitialValues({
      'theme': 'oled', 'accent': 'rosso', 'crossfadeSeconds': 4, 'volume': 0.7, 'shuffle': true, 'repeat': 'all',
      'deviceId': 'dev-v28-source', 'deviceName': 'Source device',
      'playlistSorts': '{"1":"alpha:asc"}', 'playlistShuffles': '{"1":"plus","smart:1":"shuffle"}', 'smartMixOff': ['1'],
      'notDuplicates': ['1,2'], 'reviewDismissed': ['3'], 'reviewChecked': ['4'],
      'unsyncedLyrics': ['1'], 'handWrittenLyrics': ['2'], 'manualRomanization': '{"2":"la la"}',
      'lastQueueIds': ['1', '2', '3'], 'lastQueueUser': 0, 'lastIndex': 1, 'lastPositionMs': 1234,
      'lastContextKind': 1, 'lastContextName': 'Mine', 'lastListKey': 'all',
      'offlinePlaylists': ['s:1', 'p:00000000-0000-4000-8000-000000000001'],
      'prefetchOnMobile': false, 'jamNames': ['Anna', 'Luca'],
    });
    final prefs = await SharedPreferences.getInstance();
    final covers = Directory(p.join(out.path, 'covers-src'))..createSync();
    File(p.join(covers.path, 'ck1.jpg')).writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xD9]);
    await BackupService(
      db: db, prefs: prefs, coversDir: covers, downloadsFile: File(p.join(out.path, 'none.json')),
      deviceId: 'dev-v28-source', platform: 'linux', now: () => DateTime.utc(2024, 1, 15),
    ).createBackup(p.join(out.path, 'v28_backup.zip'));
    await db.close();
  });
}
