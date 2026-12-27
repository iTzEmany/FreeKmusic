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
    this.recogQuery,
    this.recogNeeds,
    this.yieldPass,
    this.loadPassAfter,
    this.savePassAfter,
    this.passDone,
    this.markPassDone,
    this.onGenres,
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

  /// The one-off recognition re-pass (R-176), run after a clean round; without
  /// [recogQuery] there is none. [passDone] says it already ran for this
  /// `kRecogVersion`; [markPassDone] is called when it went through every track.
  final Future<List<int>> Function(int after, int limit)? recogQuery;

  /// `needsRecognition` of one track of the pass.
  final Future<bool> Function(int id)? recogNeeds;

  /// True when something else wants the runner (a new start arrived): the re-pass and the genre pass stop, their place stays.
  final bool Function()? yieldPass;
  final int Function()? loadPassAfter;
  final void Function(int id)? savePassAfter;
  final bool Function()? passDone;
  final void Function()? markPassDone;

  /// Progress of the genre pass; null when it ends.
  final void Function(({int done, int total})? progress)? onGenres;
  final int Function() _nowMs;

  /// The genre pass of the last [run]; null when none ran. [EnrichRound.limited]: a source rests.
  EnrichRound? genrePass;

  /// The parts of the main round and of the re-pass: the genres have a pass and an order of their own.
  Set<EnrichPart> _mainParts() => parts().difference(const {EnrichPart.genres});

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
  void cancel() => _runner?.cancel();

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

  EnrichRunner _newRunner(EnrichIds ids, {bool progress = true, Set<EnrichPart> Function()? only}) => _runner = EnrichRunner(
    engine: engine,
    ids: ids,
    parts: only ?? _mainParts,
    waitIdle: waitIdle,
    onProgress: progress ? onProgress : null,
    onWaiting: onWaiting,
    nowMs: _nowMs,
  );

  Future<EnrichRound> _go() async {
    genrePass = null;
    final (round, stopped) = await _main();
    if (!stopped && !passInterrupted && engine.genres != null && parts().contains(EnrichPart.genres)) {
      await _genres();
    }
    return round;
  }

  Future<void> _genres() async {
    Set<EnrichPart> only() => parts().intersection(const {EnrichPart.genres});
    final ids = GenreIds(repo, interrupt: yieldPass);
    Future<void> report() async => onGenres?.call(await ids.progress(only(), DateTime.fromMillisecondsSinceEpoch(_nowMs())));
    if ((await repo.dueGenreIds(const {}, limit: 1)).isEmpty) return;
    await report();
    final runner = EnrichRunner(
      engine: engine,
      ids: ids,
      parts: only,
      waitIdle: waitIdle,
      onWaiting: onWaiting,
      onProgress: (d, t) => onGenres?.call((done: d, total: t)),
      nowMs: _nowMs,
    );
    _runner = runner;
    try {
      genrePass = await runner.run();
      if (ids.interrupted) passInterrupted = true;
    } finally {
      onGenres?.call(null);
    }
  }

  /// The main round and the re-pass; `stopped`: cancelled or offline, nothing more to try now.
  Future<(EnrichRound, bool)> _main() async {
    pass = null;
    passInterrupted = false;
    final first = _newRunner(MarkCursor(repo, load: loadMark, save: saveMark));
    final round = await first.run();
    final clean = !(round.failed || round.allRefused || round.limited || round.endedSilent || first.cancelled);
    final stopped = first.cancelled || round.endedSilent || round.noAnswer;
    if (!clean || !passDue) return (round, stopped);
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
    return (round, runner.cancelled || r.endedSilent);
  }
}
