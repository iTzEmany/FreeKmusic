import 'package:drift/drift.dart';

import '../../core/podcast/podcast_models.dart';
import 'stream_key.dart';
import '../db/app_database.dart';
import '../podcast/episode_info_store.dart';
import 'podcast_prune.dart';
import 'track_kinds.dart';
import 'favorite_collections_repository.dart';
import '../db/chunked.dart';

part 'podcast_playback.dart';

/// A podcast with what the list shows next to it.
class PodcastSummary {
  const PodcastSummary(this.podcast, this.episodeCount, this.toListen, {this.lastEpisodeAt});

  final Podcast podcast;
  final int episodeCount;

  /// Downloaded episodes not played yet.
  final int toListen;

  /// When the newest dated episode came out.
  final int? lastEpisodeAt;
}

/// An episode and its track (with the bookmark): a file when downloaded, else a
/// streaming row made the first time it was played.
class EpisodeRow {
  const EpisodeRow(this.episode, this.track);

  final PodcastEpisode episode;
  final Track? track;

  bool get downloaded => track != null && !isRemoteEpisodePath(track!.path);
}

/// An episode the heart marks: its library row, and the episode and podcast while the app still has them
/// («Elimina podcast» keeps the hearted rows).
class LikedEpisode {
  const LikedEpisode(this.track, this.episode, this.podcast);

  final Track track;
  final PodcastEpisode? episode;
  final Podcast? podcast;

  String get title => episode?.title ?? track.title;
  String get podcastTitle => podcast?.title ?? track.album ?? track.artist ?? '';

  /// No file and no address: shown, but it cannot be played.
  bool get missing => track.missing;
}

/// An episode of a followed podcast not heard yet.
class NewEpisode {
  const NewEpisode(this.episode, this.podcast);

  final PodcastEpisode episode;
  final Podcast podcast;
}

/// Subscriptions and their episodes. Downloaded episodes also live in
/// `tracks` (kind 1); this class never touches music.
class PodcastRepository with _PodcastPlayback {
  PodcastRepository(this._db, {this.info});

  /// Keeps the feed's chapters and links; null where no feed is read.
  final EpisodeInfoStore? info;

  @override
  final AppDatabase _db;

  /// Saves a podcast (or refreshes the one with the same address) and its
  /// episodes. Returns the podcast's id. [source] and [sourceId] say where it
  /// comes from (see [Podcasts.source]); a podcast already there keeps its own. [followed] false saves it for listening only.
  Future<int> subscribe(
    String feedUrl,
    PodcastFeed feed, {
    required int now,
    int source = 0,
    String? sourceId,
    bool followed = true,
  }) async {
    final saved = await _db.transaction(() async {
      final existing = await (_db.select(
        _db.podcasts,
      )..where((p) => p.feedUrl.equals(feedUrl))).getSingleOrNull();
      final int id;
      if (existing == null) {
        id = await _db
            .into(_db.podcasts)
            .insert(
              PodcastsCompanion.insert(
                feedUrl: feedUrl,
                title: feed.title,
                author: Value(feed.author),
                imageUrl: Value(feed.imageUrl),
                addedAt: now,
                lastCheckedAt: Value(now),
                source: Value(source),
                sourceId: Value(sourceId),
                followed: Value(followed),
              ),
            );
      } else {
        id = existing.id;
        await (_db.update(_db.podcasts)..where((p) => p.id.equals(id))).write(
          PodcastsCompanion(
            title: Value(feed.title),
            author: Value(feed.author),
            imageUrl: Value(feed.imageUrl),
            lastCheckedAt: Value(now),
            // Saving without following never unfollows or follows an existing podcast.
            followed: followed ? const Value(true) : const Value.absent(),
          ),
        );
      }
      await _upsert(id, feed.episodes);
      return id;
    });
    await _remember(saved, feed.episodes);
    return saved;
  }

  /// Adds the episodes the podcast does not have yet (by `guid`) and brings the
  /// listed details of the others up to date. `played` and the download are
  /// never touched. Returns how many are new.
  Future<int> upsertEpisodes(int podcastId, List<PodcastEpisodeInfo> list) async {
    final added = await _upsert(podcastId, list);
    await _remember(podcastId, list);
    return added;
  }

  Future<void> _remember(int podcastId, List<PodcastEpisodeInfo> list) async {
    info?.sweep(() async => {for (final p in await _db.select(_db.podcasts).get()) p.id});
    info?.feedRead(podcastId, list, await episodeGuids(podcastId));
  }

  Future<int> _upsert(int podcastId, List<PodcastEpisodeInfo> list) {
    return _db.transaction(() async {
      final have = {
        for (final e in await (_db.select(
          _db.podcastEpisodes,
        )..where((e) => e.podcastId.equals(podcastId))).get())
          e.guid: e,
      };
      final fresh = <PodcastEpisodesCompanion>[];
      final seen = <String>{};
      for (final info in list) {
        if (!seen.add(info.guid)) continue; // a feed that repeats an item
        final old = have[info.guid];
        if (old == null) {
          fresh.add(
            PodcastEpisodesCompanion.insert(
              podcastId: podcastId,
              guid: info.guid,
              title: info.title,
              audioUrl: info.audioUrl,
              publishedAt: Value(info.publishedAt?.millisecondsSinceEpoch),
              durationMs: Value(info.duration?.inMilliseconds),
              mimeType: Value(info.mimeType),
              sizeBytes: Value(info.sizeBytes),
              description: Value(capDescription(info.description)),
              link: Value(info.link),
            ),
          );
        } else if (_changed(old, info)) {
          await (_db.update(
            _db.podcastEpisodes,
          )..where((e) => e.id.equals(old.id))).write(
            PodcastEpisodesCompanion(
              title: Value(info.title),
              audioUrl: Value(info.audioUrl),
              publishedAt: Value(info.publishedAt?.millisecondsSinceEpoch),
              durationMs: Value(info.duration?.inMilliseconds),
              mimeType: Value(info.mimeType),
              sizeBytes: Value(info.sizeBytes),
              description: Value(capDescription(info.description)),
              link: Value(info.link),
            ),
          );
          if (old.trackId != null && old.audioUrl != info.audioUrl) {
            await _followAddress(old.id, old.trackId!, info.audioUrl);
          }
        }
      }
      if (fresh.isNotEmpty) {
        await _db.batch((b) => b.insertAll(_db.podcastEpisodes, fresh));
        await _relinkOrphanRows(podcastId);
      }
      return fresh.length;
    });
  }

  /// A streaming row kept by a playlist or the heart when the show was removed has no episode
  /// any more: a new episode on the same address takes it back (heart, bookmark) and its album.
  Future<void> _relinkOrphanRows(int podcastId) async {
    final podcast = await byId(podcastId);
    if (podcast == null) return;
    final eps = await (_db.select(_db.podcastEpisodes)
          ..where((e) => e.podcastId.equals(podcastId) & e.trackId.isNull()))
        .get();
    final byPath = <String, PodcastEpisode>{};
    for (final e in eps) {
      final base = remotePathOf(podcast, e);
      if (base != null) byPath.putIfAbsent(base, () => e);
    }
    if (byPath.isEmpty) return;
    final t = _db.tracks;
    final linkedIds = _db.selectOnly(_db.podcastEpisodes)
      ..addColumns([_db.podcastEpisodes.trackId])
      ..where(_db.podcastEpisodes.trackId.isNotNull());
    final orphans = await inChunks(
      byPath.keys,
      (c) => (_db.select(t)..where((r) => r.kind.equals(kEpisodeKind) & r.path.isIn(c) & r.id.isNotInQuery(linkedIds))).get(),
    );
    for (final row in orphans) {
      await setTrackId(byPath[row.path]!.id, row.id);
      await (_db.update(t)..where((r) => r.id.equals(row.id))).write(
        TracksCompanion(albumKey: Value(podcastAlbumKeyOf(podcastId))),
      );
    }
  }

  Future<int> pruneGone(int id, Set<String> guids, int nowMs) => pruneGoneEpisodes(_db, id, guids, nowMs);

  /// The `guid` of every episode the podcast has.
  Future<Set<String>> episodeGuids(int podcastId) async => {
    for (final e in await (_db.select(_db.podcastEpisodes)..where((e) => e.podcastId.equals(podcastId))).get()) e.guid,
  };

  bool _changed(PodcastEpisode e, PodcastEpisodeInfo i) =>
      e.title != i.title ||
      e.audioUrl != i.audioUrl ||
      e.publishedAt != i.publishedAt?.millisecondsSinceEpoch ||
      e.durationMs != i.duration?.inMilliseconds ||
      e.mimeType != i.mimeType ||
      e.sizeBytes != i.sizeBytes ||
      e.description != capDescription(i.description) ||
      e.link != i.link;

  /// Which of [trackIds] a playlist holds or the heart marks: those rows outlive the file (R107).
  Future<Set<int>> _held(Iterable<int> trackIds) async {
    final t = _db.tracks;
    final held = t.isFavorite.equals(true) |
        t.id.isInQuery(_db.selectOnly(_db.playlistTracks)..addColumns([_db.playlistTracks.trackId]));
    final rows = await inChunks(trackIds, (c) => (_db.selectOnly(t)..addColumns([t.id])..where(t.id.isIn(c) & held)).get());
    return {for (final r in rows) r.read(t.id)!};
  }

  /// The file of [trackId] is gone and the row cannot stream (no address): when a playlist or the
  /// heart holds it, the row stays, marked missing, and this is true; else the caller drops it.
  Future<bool> keepAsMissing(int trackId) async {
    if ((await _held([trackId])).isEmpty) return false;
    await (_db.update(_db.tracks)..where((t) => t.id.equals(trackId))).write(
      const TracksCompanion(missing: Value(true)),
    );
    return true;
  }

  /// Removes the podcast, its episodes and the library rows of the ones that
  /// were downloaded, except the rows a playlist holds or the heart marks: those go back
  /// to streaming (or stay missing). Returns the file paths to delete: the caller
  /// deletes them (and only from the app's own folder).
  Future<List<String>> unsubscribe(int podcastId) async {
    final files = await _db.transaction(() async {
      final feed = (await byId(podcastId))?.feedUrl;
      if (feed != null) await FavoriteCollectionsRepository(_db).remove(FavoriteCollectionsRepository.podcast, feed);
      final episodes = await (_db.select(
        _db.podcastEpisodes,
      )..where((e) => e.podcastId.equals(podcastId))).get();
      final trackIds = [
        for (final e in episodes)
          if (e.trackId != null) e.trackId!,
      ];
      final paths = <String>[];
      if (trackIds.isNotEmpty) {
        final held = await _held(trackIds);
        final drop = <int>[];
        for (final e in episodes) {
          final id = e.trackId;
          if (id == null) continue;
          if (!held.contains(id)) {
            drop.add(id);
            continue;
          }
          final row = await _trackById(id);
          if (row == null || row.kind != kEpisodeKind) continue;
          if (isRemoteEpisodePath(row.path)) continue; // already streaming
          paths.add(row.path);
          if (!await backToRemote(e.id)) await keepAsMissing(id);
        }
        // A streaming row has an address, not a file: nothing to delete.
        final rows = await inChunks(
          drop,
          (c) => (_db.select(_db.tracks)..where((t) => t.id.isIn(c) & t.kind.equals(kEpisodeKind))).get(),
        );
        paths.addAll(
          rows.map((t) => t.path).where((p) => !isRemoteEpisodePath(p)),
        );
        for (final c in chunked(drop)) {
          await (_db.delete(_db.tracks)..where((t) => t.id.isIn(c) & t.kind.equals(kEpisodeKind))).go();
        }
      }
      await (_db.delete(
        _db.podcasts,
      )..where((p) => p.id.equals(podcastId))).go();
      return paths;
    });
    await info?.forget(podcastId);
    return files;
  }

  /// Podcast tracks (kind 1) that no episode points to and no playlist holds nor the heart marks.
  Future<List<Track>> orphanEpisodeTracks() async {
    final linked = {
      for (final e in await _db.select(_db.podcastEpisodes).get())
        if (e.trackId != null) e.trackId!,
    };
    final rows = await (_db.select(
      _db.tracks,
    )..where((t) => t.kind.equals(kEpisodeKind))).get();
    final loose = [
      for (final t in rows)
        if (!linked.contains(t.id)) t,
    ];
    final held = await _held([for (final t in loose) t.id]);
    return [
      for (final t in loose)
        if (!held.contains(t.id)) t,
    ];
  }

  @override
  Future<Podcast?> byId(int id) => (_db.select(
    _db.podcasts,
  )..where((p) => p.id.equals(id))).getSingleOrNull();

  Future<Podcast?> byFeedUrl(String feedUrl) => (_db.select(
    _db.podcasts,
  )..where((p) => p.feedUrl.equals(feedUrl))).getSingleOrNull();

  /// The saved podcast of [feedUrl], followed or not, as it changes.
  Stream<Podcast?> watchByFeedUrl(String feedUrl) => (_db.select(
    _db.podcasts,
  )..where((p) => p.feedUrl.equals(feedUrl))).watchSingleOrNull();

  Stream<Podcast?> watchById(int id) => (_db.select(
    _db.podcasts,
  )..where((p) => p.id.equals(id))).watchSingleOrNull();

  Future<List<Podcast>> all() => (_db.select(
    _db.podcasts,
  )..orderBy([(p) => OrderingTerm.asc(p.id)])).get();

  /// Only the subscribed podcasts: the ones the app refreshes on its own.
  Future<List<Podcast>> allFollowed() =>
      (_db.select(_db.podcasts)
            ..where((p) => p.followed.equals(true))
            ..orderBy([(p) => OrderingTerm.asc(p.id)]))
          .get();

  Future<void> setFollowed(int podcastId, bool followed) =>
      (_db.update(_db.podcasts)..where((p) => p.id.equals(podcastId))).write(
        PodcastsCompanion(followed: Value(followed)),
      );

  /// The followed shows, by name.
  Stream<List<PodcastSummary>> watchPodcasts() => _summaries('WHERE p.followed = 1 ORDER BY lower(p.title), p.id');

  /// The hearted shows, followed or not, the latest heart first.
  Stream<List<PodcastSummary>> watchFavorites() => _summaries(
    "JOIN favorite_collections f ON f.kind = '${FavoriteCollectionsRepository.podcast}' AND f.key = p.feed_url "
    'ORDER BY f.added_at DESC, lower(p.title), p.id',
  );

  Stream<List<PodcastSummary>> _summaries(String tail) {
    return _db
        .customSelect(
          'SELECT p.*, '
          '(SELECT COUNT(*) FROM podcast_episodes e WHERE e.podcast_id = p.id) '
          'AS episode_count, '
          '(SELECT MAX(e.published_at) FROM podcast_episodes e WHERE e.podcast_id = p.id) '
          'AS last_episode, '
          '(SELECT COUNT(*) FROM podcast_episodes e WHERE e.podcast_id = p.id '
          'AND e.played = 0 AND EXISTS (SELECT 1 FROM tracks t WHERE t.id = e.track_id '
          "AND t.path NOT LIKE 'http%' AND t.path NOT LIKE 'stream:%')) AS to_listen "
          'FROM podcasts p $tail',
          readsFrom: {_db.podcasts, _db.podcastEpisodes, _db.tracks, _db.favoriteCollections},
        )
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              PodcastSummary(
                _db.podcasts.map(r.data),
                r.read<int>('episode_count'),
                r.read<int>('to_listen'),
                lastEpisodeAt: r.readNullable<int>('last_episode'),
              ),
          ],
        );
  }

  /// Newest first (episodes without a date after the dated ones).
  Stream<List<EpisodeRow>> watchEpisodes(int podcastId) {
    final q =
        _db.select(_db.podcastEpisodes).join([
            leftOuterJoin(
              _db.tracks,
              _db.tracks.id.equalsExp(_db.podcastEpisodes.trackId),
            ),
          ])
          ..where(_db.podcastEpisodes.podcastId.equals(podcastId))
          ..orderBy([
            OrderingTerm(
              expression: _db.podcastEpisodes.publishedAt,
              mode: OrderingMode.desc,
              nulls: NullsOrder.last,
            ),
            OrderingTerm.desc(_db.podcastEpisodes.id),
          ]);
    return q.watch().map(
      (rows) => [
        for (final r in rows)
          EpisodeRow(
            r.readTable(_db.podcastEpisodes),
            r.readTableOrNull(_db.tracks),
          ),
      ],
    );
  }

  /// The hearted episodes, the latest heart first. From `tracks`: the episodes of a removed podcast stay there.
  Stream<List<LikedEpisode>> watchLikedEpisodes() {
    final t = _db.tracks, e = _db.podcastEpisodes, p = _db.podcasts;
    final q = _db.select(t).join([
      leftOuterJoin(e, e.trackId.equalsExp(t.id)),
      leftOuterJoin(p, p.id.equalsExp(e.podcastId)),
    ])
      ..where(t.kind.equals(kEpisodeKind) & t.albumKey.like('$kExternalAlbumPrefix%').not() & t.isFavorite.equals(true))
      ..orderBy([
        OrderingTerm(expression: t.favoritedAt, mode: OrderingMode.desc, nulls: NullsOrder.last),
        OrderingTerm.desc(t.id),
      ]);
    return q.watch().map(
      (rows) => [for (final r in rows) LikedEpisode(r.readTable(t), r.readTableOrNull(e), r.readTableOrNull(p))],
    );
  }

  /// The latest unplayed episodes of the followed podcasts (no date: last). Never reads `tracks`, so a
  /// playback position being saved does not run it again.
  Stream<List<NewEpisode>> watchNewEpisodes({int limit = 10}) {
    final e = _db.podcastEpisodes, p = _db.podcasts;
    final q = _db.select(e).join([innerJoin(p, p.id.equalsExp(e.podcastId))])
      ..where(p.followed.equals(true) & e.played.equals(false))
      ..orderBy([
        OrderingTerm(expression: e.publishedAt, mode: OrderingMode.desc, nulls: NullsOrder.last),
        OrderingTerm.desc(e.id),
      ])
      ..limit(limit);
    return q.watch().map((rows) => [for (final r in rows) NewEpisode(r.readTable(e), r.readTable(p))]);
  }

  /// The episode whose library row is [trackId], as it changes.
  Stream<PodcastEpisode?> watchByTrack(int trackId) => (_db.select(_db.podcastEpisodes)
        ..where((e) => e.trackId.equals(trackId))
        ..limit(1))
      .watchSingleOrNull();

  @override
  Future<PodcastEpisode?> episodeById(int id) => (_db.select(
    _db.podcastEpisodes,
  )..where((e) => e.id.equals(id))).getSingleOrNull();

  Future<void> markPlayed(int episodeId, bool played, {required int now}) =>
      (_db.update(
        _db.podcastEpisodes,
      )..where((e) => e.id.equals(episodeId))).write(
        PodcastEpisodesCompanion(
          played: Value(played),
          playedAt: Value(played ? now : null),
        ),
      );

  /// [markPlayed] for many episodes in one transaction (one write, one re-emit of the watches).
  Future<void> markPlayedMany(
    List<int> episodeIds,
    bool played, {
    required int now,
  }) => _db.transaction(() async {
    for (final chunk in chunked(episodeIds)) {
      await (_db.update(_db.podcastEpisodes)..where((e) => e.id.isIn(chunk)))
          .write(
            PodcastEpisodesCompanion(
              played: Value(played),
              playedAt: Value(played ? now : null),
            ),
          );
    }
  });

  /// For the player: marks the episode that this track is.
  Future<void> markPlayedByTrack(
    int trackId,
    bool played, {
    required int now,
  }) =>
      (_db.update(
        _db.podcastEpisodes,
      )..where((e) => e.trackId.equals(trackId))).write(
        PodcastEpisodesCompanion(
          played: Value(played),
          playedAt: Value(played ? now : null),
        ),
      );

  /// Links an episode to its downloaded track (null = no longer downloaded).
  @override
  Future<void> setTrackId(int episodeId, int? trackId) =>
      (_db.update(_db.podcastEpisodes)..where((e) => e.id.equals(episodeId)))
          .write(PodcastEpisodesCompanion(trackId: Value(trackId)));

  /// Every episode that has a downloaded track (a file, not a streaming row), with that track.
  Future<List<EpisodeRow>> downloadedEpisodes({int? podcastId}) async {
    final q = _db.select(_db.podcastEpisodes).join([
      innerJoin(
        _db.tracks,
        _db.tracks.id.equalsExp(_db.podcastEpisodes.trackId) &
            _db.tracks.path.like('http%').not() &
            _db.tracks.path.like('stream:%').not(),
      ),
    ]);
    if (podcastId != null) {
      q.where(_db.podcastEpisodes.podcastId.equals(podcastId));
    }
    return [
      for (final r in await q.get())
        EpisodeRow(r.readTable(_db.podcastEpisodes), r.readTable(_db.tracks)),
    ];
  }

  Future<PodcastEpisode?> episodeByGuid(int podcastId, String guid) =>
      (_db.select(_db.podcastEpisodes)
            ..where((e) => e.podcastId.equals(podcastId) & e.guid.equals(guid)))
          .getSingleOrNull();

  /// Runs [body] as one transaction (a download and a first play must not interleave).
  Future<T> atomically<T>(Future<T> Function() body) => _db.transaction(body);

  /// A downloaded file takes the place of the streaming row [trackId] (same row, same bookmark).
  Future<void> attachFile(int trackId, TracksCompanion file) =>
      (_db.update(_db.tracks)..where((t) => t.id.equals(trackId))).write(file);

  Future<void> setAutoDeleteDays(int podcastId, int? days) =>
      (_db.update(_db.podcasts)..where((p) => p.id.equals(podcastId))).write(
        PodcastsCompanion(autoDeleteDays: Value(days)),
      );

  Future<void> markChecked(int podcastId, int now) =>
      (_db.update(_db.podcasts)..where((p) => p.id.equals(podcastId))).write(
        PodcastsCompanion(lastCheckedAt: Value(now)),
      );

  Future<void> setCoverKey(int podcastId, String? key) =>
      (_db.update(_db.podcasts)..where((p) => p.id.equals(podcastId))).write(
        PodcastsCompanion(coverKey: Value(key)),
      );
}
