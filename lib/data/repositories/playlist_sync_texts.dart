part of 'playlist_sync_repository.dart';

/// The lyrics and listens of a sync: the page of texts sent and what this device lacks of what arrives.
mixin _PlaylistSyncTexts {
  AppDatabase get _db;

  /// What `POST /sync/texts` sends: a page of rows with lyrics, curiosities, credits or details: library tracks (kind 0)
  /// and saved streamed ones (kind 2, `saved = 1`). Rows with a text come first, by id; then the rows with only credits
  /// or details, by id, their cursor being [kCreditsOnlyBase] + id, so [after] and `next` stay plain growing integers
  /// (a 1.9.0 client stops when `next` does not grow) and a request from 0 gives it every text in the pages it had.
  /// `next` is null when it was the last page. Credits come two queries per page, not one per track.
  Future<({List<TextEntry> texts, int? next})> texts(int after) async {
    final t = _db.tracks, c = _db.trackCredits, e = _db.trackEnrich;
    final hasText = t.lyricsPlain.isNotNull() | t.lyricsSynced.isNotNull() | t.curiosities.isNotNull();
    final hasExtra = t.id.isInQuery(_db.selectOnly(c)..addColumns([c.trackId])) |
        t.id.isInQuery(_db.selectOnly(e)..addColumns([e.trackId])..where(e.details.isNotNull()));
    final kinds = t.kind.equals(kMusicKind) | (t.kind.equals(kStreamKind) & t.saved.equals(true));
    Future<List<Track>> page(int afterId, Expression<bool> cond, int limit) => (_db.select(t)
          ..where((t) => t.id.isBiggerThanValue(afterId) & kinds & cond)
          ..orderBy([(t) => OrderingTerm.asc(t.id)])
          ..limit(limit))
        .get();
    final tail = after >= kCreditsOnlyBase;
    final first = tail ? <Track>[] : await page(after, hasText, kTextsPerPage);
    final room = kTextsPerPage - first.length;
    final second = room > 0 ? await page(tail ? after - kCreditsOnlyBase : 0, hasText.not() & hasExtra, room) : <Track>[];
    final folders = {for (final f in await _db.select(_db.folders).get()) f.id: f.path};
    final rows = [...first, ...second];
    final portable = await CreditsRepository(_db).portableOfMany([for (final r in rows) r.id]);
    return (
      texts: [for (final r in rows) ?_entryOf(r, folders, portable[r.id]!)],
      next: room == 0
          ? first.last.id
          : second.length == room
              ? kCreditsOnlyBase + second.last.id
              : null,
    );
  }

  /// Null when the row has nothing to send.
  TextEntry? _entryOf(Track r, Map<int, String> folders, ({List<TrackCredit> credits, TrackDetails? details}) p) {
    final e = TextEntry(
      ref: trackRefFor(r, folders),
      plain: r.lyricsPlain,
      synced: r.lyricsSynced,
      curiosities: r.curiosities,
      credits: p.credits.take(kMaxMetaCredits).toList(),
      details: p.details,
    );
    return e.plain == null && e.synced == null && e.curiosities == null && e.credits.isEmpty && e.details == null ? null : e;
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

  /// The library file downloaded from the video of [streamKey] (only downloads keep the id), else null.
  Future<int?> _downloadedId(String? streamKey) async {
    if (streamKey == null || !streamKey.startsWith('youtube:')) return null;
    final rows = await (_db.select(_db.tracks)
          ..where((t) => t.kind.equals(kMusicKind) & t.videoId.equals(streamKey.substring('youtube:'.length)))
          ..orderBy([(t) => OrderingTerm.asc(t.missing), (t) => OrderingTerm.asc(t.id)])
          ..limit(1))
        .get();
    return rows.firstOrNull?.id;
  }

  /// [incoming]: stream keys this same plan saves or hearts: their row is made by the apply before the texts, so a
  /// text for one is kept although no row is here yet. Each kept entry is cut to the fields this device lacks.
  Future<List<TextEntry>> _newTexts(List<TextEntry> remote, Future<int?> Function(TrackRef) idOf, [Set<String> incoming = const {}]) async {
    final ids = [for (final e in remote) await idOf(e.ref)];
    final here = <int, Track>{};
    final wanted = {...ids.whereType<int>()}.toList();
    for (final chunk in chunked(wanted)) {
      for (final t in await (_db.select(_db.tracks)..where((t) => t.id.isIn(chunk))).get()) {
        here[t.id] = t;
      }
    }
    bool blank(String? s) => s == null || s.trim().isEmpty;
    final mine = await CreditsRepository(_db).portableOfMany(wanted);
    final out = <TextEntry>[];
    for (var i = 0; i < remote.length; i++) {
      final r = remote[i], t = here[ids[i]];
      if (t == null) {
        if (ids[i] == null && incoming.contains(r.ref.streamKey)) out.add(r);
        continue;
      }
      final m = mine[t.id]!;
      final e = TextEntry(
        ref: r.ref,
        plain: blank(t.lyricsPlain) ? r.plain : null,
        synced: blank(t.lyricsSynced) ? r.synced : null,
        curiosities: blank(t.curiosities) ? r.curiosities : null,
        credits: m.credits.isEmpty ? r.credits : const [],
        details: m.details == null ? r.details : null,
      );
      if (e.plain != null || e.synced != null || e.curiosities != null || e.credits.isNotEmpty || e.details != null) out.add(e);
    }
    return out;
  }

  /// The texts of [remote] that fill a field empty here (a text for a track this library lacks is left out): the
  /// filter of a page of `POST /sync/texts`, so the whole list never has to be held.
  Future<List<TextEntry>> newTexts(List<TextEntry> remote, TrackResolver resolver) =>
      remote.isEmpty ? Future.value(remote) : _newTexts(remote, _lookup(resolver));

  /// [remote] cut to what this device lacks, by the rules of the merge that writes it ([apply]): a listen not here
  /// (same track and moment) and neither removed nor cleared here (the one place of that filter, so the preview
  /// does not count it), a text for a field that is empty here. A
  /// track this library does not have is left out. [plays] false (the history is off here): no listen is kept. Only
  /// so the plan shows what would change; the merge decides.
  Future<TablesBundle> newTables(TablesBundle remote, TrackResolver resolver,
      {bool plays = true, Set<String> incoming = const {}}) async {
    if (remote.isEmpty) return remote;
    final idOf = _lookup(resolver);
    final texts = await _newTexts(remote.texts, idOf, incoming);
    final seen = {for (final r in await _db.select(_db.plays).get()) (r.trackId, r.playedAt)};
    final marks = await (_db.select(_db.syncTombstones)..where((t) => t.kind.isIn(kLocalTombstoneKinds))).get();
    final removed = {
      for (final m in marks)
        if (m.kind == TombstoneKind.play) int.tryParse(m.key),
    };
    var clearedAt = marks.where((m) => m.kind == TombstoneKind.playsCleared).firstOrNull?.deletedAt;
    if (clearedAt != null && plays && remote.plays.isNotEmpty && clearedAt > nowMs() + kTombstoneMaxFuture.inMilliseconds) {
      // Cleared with the clock ahead: real listens would stay out until that date, so it becomes now, and is saved.
      AppLog.w('sync: the history was cleared with the clock ahead, date corrected');
      clearedAt = nowMs();
      await (_db.update(_db.syncTombstones)..where((t) => t.kind.equals(TombstoneKind.playsCleared)))
          .write(SyncTombstonesCompanion(deletedAt: Value(clearedAt)));
    }
    final newPlays = <PlayEntry>[];
    for (final p in plays ? remote.plays : const <PlayEntry>[]) {
      if (removed.contains(p.playedAt) || (clearedAt != null && p.playedAt <= clearedAt)) continue;
      final id = await idOf(p.ref);
      if (id != null && seen.add((id, p.playedAt))) newPlays.add(p);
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
    // Newest wins (TraitsEntry), one entry per song; a streamed one not here yet is kept when this plan saves it,
    // else it goes to the downloaded file of that video, if any.
    final traits = <Object, TraitsEntry>{};
    if (remote.traits.isNotEmpty) {
      final here = await TrackTraitsRepository(_db).manualTraits();
      final limit = manualDateLimit(nowMs());
      for (final e in remote.traits) {
        var id = await idOf(e.ref);
        final saved = id == null && incoming.contains(e.ref.streamKey);
        if (!saved) id ??= await _downloadedId(e.ref.streamKey);
        final key = id ?? (saved ? e.ref.streamKey : null);
        final mine = here[id]?.updatedAt ?? -1;
        if (key == null || e.manual.updatedAt <= (mine > limit ? -1 : mine)) continue;
        if (e.manual.updatedAt > (traits[key]?.manual.updatedAt ?? -1)) traits[key] = e;
      }
    }
    return TablesBundle(
      trims: trims,
      traits: traits.values.toList(),
      excluded: excluded,
      texts: texts,
      plays: newPlays,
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
