import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/app_log.dart';
import '../../../core/clock.dart';
import '../../../data/db/app_database.dart';
import '../../covers/cover_store.dart' show TrackOwnCover;
import '../../../data/repositories/credits_repository.dart' show decodeRec;
import '../../../data/repositories/track_repository.dart';
import '../catalog/cover_fetcher.dart';
import 'credits_enricher.dart';
import '../catalog/curiosity_service.dart';
import 'enrich_commit.dart';
import 'enrich_gather.dart';
import 'track_memo.dart';
import '../../../data/repositories/enrich_parts.dart';
import 'enrich_writer.dart';
import 'genre_enricher.dart';
import '../net/http_client.dart' show RateLimiter;
import '../catalog/lyrics_chain.dart';
import '../catalog/musicbrainz_client.dart' show MusicBrainzClient;
import 'metadata_resolver.dart';
import '../search/query_cleaner.dart';
import 'channel_detector.dart' show tagsDubious;
import '../../../data/repositories/track_identity.dart';
import 'track_recognizer.dart';
import '../../../core/artist_key.dart';

export 'enrich_gather.dart' show CommitResult, EnrichGather, GatherSignal;

bool _never() => false;

/// Whether a track is worth asking «who is this?» even with no part due (the
/// base of the one-time pass over what was enriched before, R-176/D-301; the
/// pass itself needs its own cursor): [stored] is its saved identity, none of
/// this version, and the tags are dubious or the meta or the curiosities are
/// empty. A hand-edited track never is.
bool needsRecognition(Track t, TrackEnrichData? e, Recognition? stored) {
  if (t.userEdited || stored?.v == kRecogVersion) return false;
  final at = DateTime.fromMillisecondsSinceEpoch(nowMs());
  // retryNone: «empty», whatever the «nothing» marks say.
  bool empty(EnrichPart p) => isDue(p, t, e, at, mode: AskMode.retryNone);
  return tagsDubious(t) || empty(EnrichPart.meta) || empty(EnrichPart.curio);
}

/// The one engine that fills a track's parts: [gather] asks the sources,
/// [commit] writes, [completeOne] does both. Never calls `EnrichmentService`.
class EnrichEngine {
  EnrichEngine({
    required this.db,
    required this.tracks,
    required this.resolver,
    required this.covers,
    required this.chain,
    this.credits,
    this.curiosities,
    required this.language,
    this.useCredits = _never,
    this.genres,
    this.recognizer,
    this.onSure,
    RateLimiter? limiter,
  }) : limiter = limiter ?? RateLimiter(),
       _writer = EnrichWriter(db) {
    _committer = EnrichCommitter(
      db,
      tracks,
      _writer,
      credits: credits,
      curiosities: curiosities,
      onSure: onSure,
    );
  }

  final AppDatabase db;
  final TrackRepository tracks;
  final MetadataResolver resolver;
  final CoverFetcher covers;
  final LyricsChain chain;

  /// Credit sources and store, used only while [useCredits] (the user's
  /// «Credits and details» option, off by default) says so.
  final CreditsEnricher? credits;
  final bool Function() useCredits;
  bool get _creditsOn => useCredits() && credits != null;

  /// The automatic curiosity search (`curio` part); without it that part is skipped.
  final CuriosityService? curiosities;
  final String Function() language;

  /// The genre labels (phase 273); without it that part is skipped.
  final GenreEnricher? genres;

  /// Who the track is, asked before the parts; without it nothing new is
  /// asked and no `rec` is written.
  final TrackRecognizer? recognizer;

  /// Applies a sure recognition after the commit (`TrackCorrections`); without it none is.
  final Future<void> Function(Track, Recognition)? onSure;

  /// The pause between online lookups.
  final RateLimiter limiter;
  final EnrichWriter _writer;
  late final EnrichCommitter _committer;

  /// Tracks gathered and not yet committed: a second gather of the same id
  /// asks nothing, and [completeOne] waits for the commit.
  final _inFlight = <int, ({EnrichGather owner, Completer<void> done})>{};

  /// Fills [parts] of one track; the caller says which are on: [gather] then
  /// [commit] of one track. Waits first for a gather of the same track.
  Future<Map<EnrichPart, PartOutcome>> completeOne(
    int trackId,
    Set<EnrichPart> parts, {
    bool force = false,
    CancelToken? cancel,
  }) async {
    for (var w = _inFlight[trackId]; w != null; w = _inFlight[trackId]) {
      await w.done.future;
    }
    Future<EnrichGather> read() => gather(
      trackId,
      parts,
      mode: force ? AskMode.force : AskMode.due,
      cancel: cancel,
    );
    // A forced run must not be answered from the MusicBrainz cache (D-683).
    final g = await (force ? MusicBrainzClient.fresh(read) : read());
    return (await commit([g])).single.out;
  }

  void _release(EnrichGather g) {
    final e = _inFlight[g.trackId];
    if (e == null || !identical(e.owner, g)) return;
    _inFlight.remove(g.trackId);
    e.done.complete();
  }

  /// The reading half of [completeOne]: asks the sources and writes nothing
  /// to the database (the cover file is the only thing saved). A part is asked
  /// for only when empty and [isDue] under [mode] (see [AskMode]). Metadata
  /// and lyrics are asked side by side, then credits, then curiosities. The
  /// caller sets the pace. A track already in flight comes back all `skipped`.
  Future<EnrichGather> gather(
    int trackId,
    Set<EnrichPart> parts, {
    AskMode mode = AskMode.due,
    CancelToken? cancel,
  }) async {
    final g = EnrichGather(trackId, {
      for (final p in parts) p: PartOutcome.skipped,
    });
    if (_inFlight.containsKey(trackId)) return g;
    _inFlight[trackId] = (
      owner: g,
      done: Completer<void>(),
    ); // before the first await
    try {
      await withTrackMemo(() => _gather(g, parts, mode, cancel));
    } on Object {
      _release(g);
      rethrow;
    }
    if (g.track == null) _release(g);
    return g;
  }

  Future<void> _gather(
    EnrichGather g,
    Set<EnrichPart> parts,
    AskMode mode,
    CancelToken? cancel,
  ) async {
    final trackId = g.trackId, out = g.out;
    final t = await tracks.getById(trackId);
    if (t == null) return;
    g.track = t;
    g.mode = mode;
    final enrich = await (db.select(
      db.trackEnrich,
    )..where((e) => e.trackId.equals(trackId))).getSingleOrNull();
    final now = g.now = nowMs();
    final at = DateTime.fromMillisecondsSinceEpoch(now);
    bool? hasCredits; // read once, only when credits are due-checked
    final hasGenres = genres != null && parts.contains(EnrichPart.genres) && await genres!.done(trackId);
    Future<Set<EnrichPart>> dueUnder(AskMode m) async {
      bool due(EnrichPart p) =>
          parts.contains(p) && isDue(p, t, enrich, at, mode: m);
      return {
        if (due(EnrichPart.meta)) EnrichPart.meta,
        if (due(EnrichPart.lyrics)) EnrichPart.lyrics,
        if (due(EnrichPart.synced)) EnrichPart.synced,
        if (_creditsOn &&
            parts.contains(EnrichPart.credits) &&
            credits!.canAsk &&
            (m == AskMode.force ||
                isDue(
                  EnrichPart.credits,
                  t,
                  enrich,
                  at,
                  mode: m,
                  hasCredits: hasCredits ??= (await credits!.repo.creditsOf(
                    trackId,
                  )).isNotEmpty,
                )))
          EnrichPart.credits,
        if (curiosities != null && due(EnrichPart.curio)) EnrichPart.curio,
        if (genres != null &&
            parts.contains(EnrichPart.genres) &&
            isDue(EnrichPart.genres, t, enrich, at, mode: m, hasGenres: hasGenres))
          EnrichPart.genres,
      };
    }

    var todo = await dueUnder(mode);
    // Who the track is: a saved answer of this version, else asked now (only
    // when a part is due). Without an identity everything below is as before.
    // A hand-edited track keeps its tags: no recognition, no saved identity used.
    var known = t.userEdited ? null : decodeRec(enrich?.details, trackId);
    if (known?.v != kRecogVersion) known = null;
    Future<ResolvedMeta?>? probe; // the text search the recognizer made
    if (recognizer != null &&
        !t.userEdited &&
        known == null &&
        (todo.any((p) => p != EnrichPart.genres) || (todo.isEmpty && needsRecognition(t, enrich, known)))) {
      final r = await attemptSource(
        'recognition',
        () => recognizer!.recognize(
          t,
          cancel: cancel,
          // Invariant 2: no metadata search the engine would not have made.
          textProbe: !todo.contains(EnrichPart.meta)
              ? null
              : (t, c, cancel) => probe = resolver
                    .resolve(t, c, cancel, t.genre == null, strict: true)
                    .timeout(const Duration(seconds: 25)),
        ),
        timeout: false,
      );
      final o = r.value;
      known = g.rec = o?.rec;
      // Alive when a source answered or refused; a «nothing» asked of no one proves nothing.
      g.recAsked = o != null && (o.asked || o.limited);
      // An identity that differs from the tags: the «nothing» marks were set for wrong ones.
      final id = known?.identity;
      if (id != null &&
          mode == AskMode.due &&
          (matchKey(id.title) != matchKey(t.title) ||
              matchKey(id.artist) != matchKey(t.artist ?? ''))) {
        todo = await dueUnder(AskMode.retryNone);
      }
    }
    if (known != null && !known.usable) {
      known = null; // discarded: searches use the tags
    }
    final identity = known?.identity;
    final q =
        identity?.applyTo(t) ?? t; // only for the searches: writes use [t]
    final doMeta = todo.contains(EnrichPart.meta);
    final doLyrics = todo.contains(EnrichPart.lyrics);
    final doSynced = todo.contains(EnrichPart.synced);
    final doCredits = todo.contains(EnrichPart.credits);
    final doCurio = todo.contains(EnrichPart.curio);
    // now = searched with nothing, null = found
    void settle(EnrichPart p, PartOutcome o) => g.settle(p, o, now);

    final c = cleanSearchQuery(q.title, q.artist ?? '');
    final Future<({ResolvedMeta? value, bool failed, bool limited})>? metaF =
        !doMeta
        ? null
        : attemptSource(
            'metadata',
            () =>
                probe != null &&
                    (identity == null || known?.src == RecogSource.text)
                ? probe! // the same search, not asked twice
                : resolver.resolve(q, c, cancel, t.genre == null, strict: true),
          );
    final lyrF = doLyrics || doSynced
        ? attemptSource(
            'lyrics',
            () => chain.find(
              q,
              wantSynced: parts.contains(EnrichPart.synced),
              cancel: cancel,
            ),
            timeout: false,
          )
        : null;
    // Both settle before a cancellation is rethrown.
    await Future.wait<Object?>([?metaF, ?lyrF]);
    final meta = g.meta = (await metaF)?.value;
    // Settled in [commit]: «found» means a field was filled.
    final metaAsked = g.metaAsked = metaF != null && !(await metaF).failed;
    if (metaF != null && !metaAsked) {
      out[EnrichPart.meta] = lostOutcome((await metaF).limited);
    }
    if (lyrF != null) {
      final r = await lyrF;
      final res = r.value;
      if (res?.instrumental ?? false) g.instrumental = true;
      final text = res?.lyrics;
      final hasPlain = text?.plain?.isNotEmpty ?? false;
      final hasSynced = text?.synced?.isNotEmpty ?? false;
      final lost =
          r.failed ||
          (res?.failed ?? false); // no answer is not an empty answer
      final lostO = lostOutcome(r.limited || (res?.limited ?? false));
      if (doLyrics) {
        g.plain = hasPlain ? text!.plain : null;
        settle(
          EnrichPart.lyrics,
          hasPlain || hasSynced
              ? PartOutcome.found
              : lost
              ? lostO
              : PartOutcome.none,
        );
      }
      if (hasSynced) g.synced = text!.synced;
      if (parts.contains(EnrichPart.synced) &&
          (doSynced || (doLyrics && hasPlain))) {
        settle(
          EnrichPart.synced,
          hasSynced
              ? PartOutcome.found
              : r.failed || (res?.syncedFailed ?? false)
              ? lostO
              : PartOutcome.none,
        );
      }
    }

    throwIfCancelled(cancel);
    if (doCredits) {
      final r = await attemptSource(
        'credits',
        () => credits!.fetch(
          t,
          meta?.hit,
          cancel,
          knownMbid: known != null && known.sure ? identity?.mbid : null,
        ),
        timeout: false,
      );
      final creditsPart = g.credits = r.value;
      // CreditsEnricher.save writes the credits mark itself.
      out[EnrichPart.credits] = creditsPart == null
          ? lostOutcome(r.limited)
          : creditsPart.credits.isNotEmpty
          ? PartOutcome.found
          : creditsPart.complete
          ? PartOutcome.none
          : lostOutcome(creditsPart.limited);
    }
    throwIfCancelled(cancel);
    if (doCurio) {
      final r = await attemptSource(
        'curiosity',
        () => curiosities!.find(
          q,
          language(),
          cancel: cancel,
          original: known?.original,
        ),
        timeout: false,
      );
      final l = g.curio = r.value;
      if (l == null || l.outcome.failed) {
        out[EnrichPart.curio] = lostOutcome(r.limited);
      } else if (l.pair.song == null && l.outcome.songLimited) {
        out[EnrichPart.curio] = PartOutcome.limited;
      } else {
        // The part is the track's own text: an artist bio alone leaves it empty.
        settle(
          EnrichPart.curio,
          l.pair.song != null ? PartOutcome.found : PartOutcome.none,
        );
      }
    }

    throwIfCancelled(cancel);
    // After the others: it uses the recording id they found.
    if (todo.contains(EnrichPart.genres)) {
      final r = g.genres = await genres!.gather(
        t,
        // A hand-edited track may be another recording than the stored one.
        mbid: (known != null && known.sure ? identity?.mbid : null) ?? (t.userEdited ? null : enrich?.mbid) ?? g.credits?.mbid,
        cancel: cancel,
      );
      // One source resting with the other alive is no sign of offline: skipped, not silent.
      out[EnrichPart.genres] = r.limited
          ? PartOutcome.limited
          : r.found
          ? PartOutcome.found
          : r.broken
          ? PartOutcome.failed
          : r.failed || r.waiting
          ? PartOutcome.skipped
          : PartOutcome.none;
    }

    // The cover file is saved here (network); [commit] only points the album at it.
    final url = metaAsked ? meta?.match.artworkUrl : null;
    // Never over a hand-made cover (cover_source > 0) or an existing one.
    if (url != null && !t.hasOwnCover && t.coverSource == 0) {
      final album = fillableFields(t).contains(EnrichField.album)
          ? meta!.match.album
          : null;
      final key = _writer.albumKeyOf(t, null, album);
      try {
        // A file saved earlier (by another track of the album) is reused.
        g.cover = await covers.fetch(key, url, cancel: cancel);
        g.coverAlbum = key;
      } on Object catch (e, st) {
        if (e is DioException && CancelToken.isCancel(e)) rethrow;
        if (e is Error) {
          AppLog.e('completion: cover of track $trackId failed', e, st);
        } else {
          AppLog.w('completion: cover of track $trackId failed', e, st);
        }
      }
    }
  }

  /// The writing half of [completeOne]: `tracks` (empty columns only), the
  /// cover, `track_credits`, the curiosities and `track_enrich` of every item
  /// in ONE transaction (a block of tracks costs one write to the library,
  /// not one per track). A track whose write fails is logged and its parts
  /// come out `failed`; the others are kept. Returns one result per item.
  Future<List<CommitResult>> commit(List<EnrichGather> items) async {
    final lost = <int>{};
    final fixes = <(Track, Recognition)>[];
    try {
      await db.transaction(() async {
        for (final g in items) {
          if (g.track == null) continue;
          try {
            final fix = await db.transaction(() => _committer.commitOne(g));
            if (fix != null) fixes.add(fix);
          } on Object catch (e, st) {
            if (e is Error) {
              AppLog.e('completion: track ${g.trackId} not saved', e, st);
            } else {
              AppLog.w('completion: track ${g.trackId} not saved', e, st);
            }
            lost.add(g.trackId);
            g.out.updateAll(
              (_, o) => o == PartOutcome.skipped ? o : PartOutcome.failed,
            );
          }
        }
      });
    } finally {
      items.forEach(_release);
    }
    // Only after the outer transaction held: a rollback leaves nothing to apply.
    await _committer.runCorrections(fixes);
    await _committer.saveShopLabels(items.where((g) => g.track != null && !lost.contains(g.trackId)));
    return [
      for (final g in items)
        (trackId: g.trackId, out: g.out, lost: lost.contains(g.trackId)),
    ];
  }
}
