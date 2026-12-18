part of 'playlist_sync_repository.dart';

/// The lyrics, listens and tags of a sync: the page of texts sent and what this device lacks of what arrives.
mixin _PlaylistSyncTexts {
  AppDatabase get _db;

  /// What `POST /sync/texts` sends: a page of library tracks (kind 0) with lyrics or curiosities, after id [after];
  /// `next` is the last id of a full page, null when it was the last one.
  Future<({List<TextEntry> texts, int? next})> texts(int after) async {
    final rows = await (_db.select(_db.tracks)
          ..where((t) =>
              t.id.isBiggerThanValue(after) &
              t.kind.equals(kMusicKind) &
              (t.lyricsPlain.isNotNull() | t.lyricsSynced.isNotNull() | t.curiosities.isNotNull()))
          ..orderBy([(t) => OrderingTerm.asc(t.id)])
          ..limit(kTextsPerPage))
        .get();
    final folders = {for (final f in await _db.select(_db.folders).get()) f.id: f.path};
    return (
      texts: [
        for (final t in rows)
          TextEntry(ref: trackRefFor(t, folders), plain: t.lyricsPlain, synced: t.lyricsSynced, curiosities: t.curiosities),
      ],
      next: rows.length == kTextsPerPage ? rows.last.id : null,
    );
  }

  /// The id here of a track reference (null: not here), asked once per distinct track.
  Future<int?> Function(TrackRef) _lookup(TrackResolver resolver) {
    final tracks = StreamRowRepository(_db), seen = <String, int?>{};
    return (r) async {
      final k = refKey(r);
      if (seen.containsKey(k)) return seen[k];
      final key = r.streamKey;
      return seen[k] = key == null ? resolver.resolve(r) : (await tracks.streamRow(key))?.id;
    };
  }

  Future<List<TextEntry>> _newTexts(List<TextEntry> remote, Future<int?> Function(TrackRef) idOf) async {
    final ids = [for (final e in remote) await idOf(e.ref)];
    final here = <int, Track>{};
    final wanted = {...ids.whereType<int>()}.toList();
    for (final chunk in chunked(wanted)) {
      for (final t in await (_db.select(_db.tracks)..where((t) => t.id.isIn(chunk))).get()) {
        here[t.id] = t;
      }
    }
    bool blank(String? s) => s == null || s.trim().isEmpty;
    return [
      for (var i = 0; i < remote.length; i++)
        if (here[ids[i]] case final t?)
          if ((blank(t.lyricsPlain) && remote[i].plain != null) ||
              (blank(t.lyricsSynced) && remote[i].synced != null) ||
              (blank(t.curiosities) && remote[i].curiosities != null))
            remote[i],
    ];
  }

  /// The texts of [remote] that fill a field empty here (a text for a track this library lacks is left out): the
  /// filter of a page of `POST /sync/texts`, so the whole list never has to be held.
  Future<List<TextEntry>> newTexts(List<TextEntry> remote, TrackResolver resolver) =>
      remote.isEmpty ? Future.value(remote) : _newTexts(remote, _lookup(resolver));

  /// [remote] cut to what this device lacks, by the rules of the merge that writes it ([apply]): a listen not here
  /// (same track and moment), a tag not here, a tag of a track not here yet, a text for a field that is empty here. A
  /// track this library does not have is left out. [plays] false (the history is off here): no listen is kept. Only
  /// so the plan shows what would change; the merge decides.
  Future<TablesBundle> newTables(TablesBundle remote, TrackResolver resolver, {bool plays = true}) async {
    if (remote.isEmpty) return remote;
    final idOf = _lookup(resolver);
    final texts = await _newTexts(remote.texts, idOf);
    final seen = {for (final r in await _db.select(_db.plays).get()) (r.trackId, r.playedAt)};
    final newPlays = <PlayEntry>[];
    for (final p in plays ? remote.plays : const <PlayEntry>[]) {
      final id = await idOf(p.ref);
      if (id != null && seen.add((id, p.playedAt))) newPlays.add(p);
    }
    final tagIds = {for (final t in await _db.select(_db.userTags).get()) t.name.toLowerCase(): t.id};
    final linked = {for (final r in await _db.select(_db.trackTags).get()) (r.trackId, r.tagId)};
    final tagged = <TaggedTrack>[];
    for (final t in remote.tagged) {
      final id = await idOf(t.ref);
      if (id == null) continue;
      final news = [
        for (final name in t.tags)
          if (!linked.contains((id, tagIds[name.toLowerCase()]))) name,
      ];
      if (news.isNotEmpty) tagged.add(TaggedTrack(ref: t.ref, tags: news));
    }
    // Last write wins (ExcludeEntry): news only when the flag differs and the remote date is newer (none here = -1); on a tie «excluded» wins.
    final excluded = <ExcludeEntry>[];
    if (remote.excluded.isNotEmpty) {
      final t = _db.tracks;
      final here = {
        for (final r in await (_db.selectOnly(t)..addColumns([t.id, t.excludeFromStats, t.excludeFromStatsAt])).get())
          r.read(t.id)!: (r.read(t.excludeFromStats)!, r.read(t.excludeFromStatsAt) ?? -1),
      };
      for (final e in remote.excluded) {
        final id = await idOf(e.ref);
        final local = id == null ? null : here[id];
        if (local != null && local.$1 != e.excluded && (e.at > local.$2 || (e.at == local.$2 && e.excluded))) excluded.add(e);
      }
    }
    // Newest wins (TrimEntry): a strictly newer date than here (none here = -1), one entry per track (the newest). A
    // trim is ignored when checkTrim refuses it against the local file length, or when the sender's file lasts
    // another time than ours (another rip: the points would cut the wrong part, R-395), so a wrong point never plays.
    final best = <int, TrimEntry>{};
    if (remote.trims.isNotEmpty) {
      final t = _db.tracks;
      final here = {
        for (final r in await (_db.selectOnly(t)..addColumns([t.id, t.durationMs, t.trimUpdatedAt, t.kind])).get())
          r.read(t.id)!: (r.read(t.durationMs) ?? 0, r.read(t.trimUpdatedAt) ?? -1, r.read(t.kind)),
      };
      for (final e in remote.trims) {
        final id = await idOf(e.ref), local = id == null ? null : here[id];
        if (local == null || local.$3 != kMusicKind || e.at <= local.$2 || e.at <= (best[id!]?.at ?? -1)) continue;
        if (e.startMs != null || e.endMs != null) {
          final sent = e.ref.durationMs;
          final err = sent > 0 && local.$1 > 0 && (sent - local.$1).abs() > TrimPolicy.toleranceMs
              ? 'another file'
              : checkTrim(e.startMs, e.endMs, local.$1);
          if (err != null) {
            AppLog.w('sync: trim of "${e.ref.title}" ignored ($err)');
            continue;
          }
        }
        best[id] = e;
      }
    }
    final trims = best.values.toList();
    return TablesBundle(
      trims: trims,
      excluded: excluded,
      texts: texts,
      plays: newPlays,
      tags: [for (final t in remote.tags) if (!tagIds.containsKey(t.name.toLowerCase())) t],
      tagged: tagged,
    );
  }

  /// A track's play count and last play follow its listens: the larger of what it had and what its listens say
  /// (as the backup restore does for the counters it brings), for the tracks [ids].
  Future<void> _refreshPlayStats(Iterable<int> ids) async {
    final all = {...ids}.toList();
    for (final chunk in chunked(all)) {
      await _db.customUpdate(
        'UPDATE tracks SET '
        'play_count = MAX(play_count, (SELECT COUNT(*) FROM plays WHERE track_id = tracks.id)), '
        'last_played_at = MAX(COALESCE(last_played_at, 0), COALESCE((SELECT MAX(played_at) FROM plays WHERE track_id = tracks.id), 0)) '
        'WHERE id IN (${List.filled(chunk.length, '?').join(',')})',
        variables: [for (final id in chunk) Variable.withInt(id)],
        updates: {_db.tracks},
      );
    }
  }
}
