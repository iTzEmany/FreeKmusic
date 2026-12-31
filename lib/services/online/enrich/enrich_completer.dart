import 'dart:async';

import '../../../core/clock.dart';
import '../../../data/repositories/credits_repository.dart';
import 'enrich_engine.dart';
import '../../../data/repositories/enrich_parts.dart';
import 'enrich_runner.dart';

export 'enrich_runner.dart' show EnrichRound;

/// Completes the library in the background: one [EnrichRunner] at a time,
/// over the library from the bookmark. The state lives in the database, so a
/// new run simply carries on where the last one stopped.
class EnrichCompleter {
  EnrichCompleter({
    required this.engine,
    required this.repo,
    required this.parts,
    required this.waitIdle,
    this.onProgress,
    this.onWaiting,
    this.loadMark,
    this.saveMark,
    this.loadCurioMark,
    this.saveCurioMark,
    this.recogQuery,
    this.recogNeeds,
    this.yieldPass,
    this.loadPassAfter,
    this.savePassAfter,
    this.passDone,
    this.markPassDone,
    this.onGenres,
    this.onGenrePass,
    this.onCurio,
    int Function()? nowMs,
  }) : _nowMs = nowMs ?? _clock;

  static int _clock() => nowMs();

  final EnrichEngine engine;
  final CreditsRepository repo;

  /// The parts the switches turn on, read at each chunk.
  final Set<EnrichPart> Function() parts;

  /// Completes when the user leaves the app alone (and no pause is on).
  final Future<void> Function() waitIdle;

  /// After each committed block: tracks complete, tracks in all.
  final void Function(int complete, int total)? onProgress;

  /// See [EnrichRunner.onWaiting].
  final void Function(bool waiting)? onWaiting;

  /// Bookmark: the last track tried, so a run starts after it. Without them
  /// every run starts from the first track.
  final int Function()? loadMark;
  final void Function(int id)? saveMark;

  /// The same for the curiosities round (D-1551): two rounds never share a bookmark.
  final int Function()? loadCurioMark;
  final void Function(int id)? saveCurioMark;

  /// The one-off recognition re-pass (R-176), run after a clean round; without
  /// [recogQuery] there is none. [passDone] says it already ran for this
  /// `kRecogVersion`; [markPassDone] is called when it went through every track.
  final Future<List<int>> Function(int after, int limit)? recogQuery;

  /// `needsRecognition` of one track of the pass.
  final Future<bool> Function(int id)? recogNeeds;

  /// True when something else wants the runner (a new start arrived): the re-pass and the genre pass stop, their place stays (the curiosities round too).
  final bool Function()? yieldPass;
  final int Function()? loadPassAfter;
  final void Function(int id)? savePassAfter;
  final bool Function()? passDone;
  final void Function()? markPassDone;

  /// Progress of the genre pass; null when it ends.
  final void Function(({int done, int total})? progress)? onGenres;
  /// Progress of the curiosities round, moving at each track; null when it ends.
  final void Function(({int done, int total})? progress)? onCurio;

  /// The genre pass just ended, with the curiosities still to come.
  final Future<void> Function(EnrichRound pass)? onGenrePass;
  final int Function() _nowMs;

  /// The genre pass of the last [run]; null when none ran. [EnrichRound.limited]: a source rests.
  EnrichRound? genrePass;

  /// The parts of the re-pass and of the progress line: the genres have a pass and an order of their own.
  Set<EnrichPart> _mainParts() => parts().difference(const {EnrichPart.genres});
  Set<EnrichPart> _firstParts() => parts().difference(const {EnrichPart.genres, EnrichPart.curio});
  Set<EnrichPart> _curioParts() => parts().intersection(const {EnrichPart.curio});

  /// The re-pass that followed the last [run]; null when none ran.
  EnrichRound? pass;

  /// The re-pass or the genre pass stopped for other work and has more to do: run again.
  bool passInterrupted = false;

  /// The re-pass is wired, not done for this version, and a part is on.
  bool get passDue => recogQuery != null && !(passDone?.call() ?? false) && _mainParts().isNotEmpty;

  EnrichRunner? _runner;
  Future<EnrichRound>? _current;

  bool get running => _current != null;

  /// The request in flight is aborted (that track is not tried, the bookmark
  /// stays before it), no track is started, and a wait for the user ends at once.
  void cancel() {
    _cancelled = true;
    _runner?.cancel();
  }

  var _cancelled = false;

  /// A [cancel] between two rounds reaches the next one too.
  EnrichRunner _use(EnrichRunner r) {
    _runner = r;
    if (_cancelled) r.cancel();
    return r;
  }

  /// One run until nothing is due, [cancel] or an error, then the re-pass if
  /// it is due. Called during a run it joins it: the same future comes back.
  Future<EnrichRound> run() {
    final current = _current;
    if (current != null) return current;
    return _current = _go().whenComplete(() {
      _current = null;
      _runner = null;
    });
  }

  EnrichRunner _newRunner(EnrichIds ids, {bool progress = true, Set<EnrichPart> Function()? only, bool Function()? yielding, void Function()? onTrack}) => _use(EnrichRunner(
    yielding: yielding,
    onTrack: onTrack,
    engine: engine,
    ids: ids,
    parts: only ?? _mainParts,
    waitIdle: waitIdle,
    onProgress: progress ? onProgress : null,
    onWaiting: onWaiting,
    nowMs: _nowMs,
  ));

  /// Main round (no curiosities, no genres), genre pass, curiosities round, re-pass (D-1551): the genres are
  /// quick to ask and were starved behind thousands of curiosities. Credits stay first: their recording id
  /// serves the genre part.
  Future<EnrichRound> _go() async {
    genrePass = null;
    pass = null;
    passInterrupted = false;
    _cancelled = false;
    MarkCursor cursor(int Function()? load, void Function(int)? save) =>
        MarkCursor(repo, load: load, save: save, counted: _mainParts);
    final round = await _newRunner(cursor(loadMark, saveMark), only: _firstParts).run();
    if (!_cancelled && engine.genres != null && parts().contains(EnrichPart.genres)) await _genres();
    if (_cancelled || passInterrupted) return round;
    if (_curioParts().isNotEmpty) {
      // Gives way to a new start (new songs, «Ricontrolla», the genre retry): the next run goes through the
      // genres first, then carries the curiosities on from their bookmark.
      final counts = await repo.enrichCounts(_curioParts(), DateTime.fromMillisecondsSinceEpoch(_nowMs()));
      var done = counts.complete;
      void report() => onCurio?.call((done: done < counts.total ? done : counts.total, total: counts.total));
      report();
      try {
        final runner = _newRunner(cursor(loadCurioMark, saveCurioMark), only: _curioParts, yielding: yieldPass, onTrack: () {
          done++;
          report();
        });
        round.add(await runner.run());
      } finally {
        onCurio?.call(null);
      }
    }
    final clean = !(round.failed || round.allRefused || round.limited || round.endedSilent || _cancelled);
    if (clean && passDue) await _recogPass();
    return round;
  }

  Future<void> _genres() async {
    Set<EnrichPart> only() => parts().intersection(const {EnrichPart.genres});
    final ids = GenreIds(repo, interrupt: yieldPass);
    Future<void> report() async => onGenres?.call(await ids.progress(only(), DateTime.fromMillisecondsSinceEpoch(_nowMs())));
    if ((await repo.dueGenreIds(const {}, limit: 1)).isEmpty) return;
    await report();
    final runner = _use(EnrichRunner(
      engine: engine,
      ids: ids,
      parts: only,
      waitIdle: waitIdle,
      onWaiting: onWaiting,
      onProgress: (d, t) => onGenres?.call((done: d, total: t)),
      nowMs: _nowMs,
    ));
    try {
      genrePass = await runner.run();
      if (ids.interrupted) passInterrupted = true;
    } finally {
      onGenres?.call(null);
    }
    await onGenrePass?.call(genrePass!);
  }

  Future<void> _recogPass() async {
    final ids = RecogPassIds(
      recogQuery!,
      recogNeeds ?? (_) async => true,
      load: loadPassAfter,
      save: savePassAfter,
      // Only a new start stops the pass; tracks that stay due after a clean round would loop forever.
      interrupt: () async => yieldPass?.call() ?? false,
    );
    final runner = _newRunner(ids, progress: false);
    final r = pass = await runner.run();
    final healthy = !(r.failed || r.endedSilent || r.limited || runner.cancelled);
    final whole = await ids.complete(healthy: healthy);
    passInterrupted = ids.interrupted;
    if (whole && healthy) {
      savePassAfter?.call(0); // the next version starts from the first track
      markPassDone?.call();
    }
  }
}
