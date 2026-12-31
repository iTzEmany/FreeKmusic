/// «Ricontrolla i generi» (D-1553) and why the genre search is not running.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock.dart';
import '../core/fire_and_log.dart';
import '../core/network_kind.dart';
import '../data/repositories/enrich_parts.dart';
import 'database_providers.dart';
import 'enrich_completer_providers.dart';
import 'jam_providers.dart';
import 'online_providers.dart';
import 'settings_providers.dart';
import 'shuffle_plus_providers.dart' show networkProbeProvider;

/// Why songs wait for the genre search.
enum GenreWait { off, paused, jam, offline, metered, waiting, otherFirst, resting }

/// Songs still to go through the genre part.
final genresPendingProvider = StreamProvider.autoDispose<bool>(
  (ref) => ref
      .watch(creditsRepositoryProvider)
      .watchEnrichCounts(const {EnrichPart.genres}, DateTime.fromMillisecondsSinceEpoch(nowMs()))
      .map((c) => c.complete < c.total),
);

final _networkProvider = StreamProvider.autoDispose<NetworkKind>((ref) async* {
  final probe = ref.watch(networkProbeProvider);
  yield await probe.current();
  await for (final _ in probe.changes) {
    yield await probe.current();
  }
});

/// The one reason to show; null when the pass runs, or nothing waits.
final genreWaitProvider = Provider.autoDispose<GenreWait?>((ref) {
  if (!(ref.watch(genresPendingProvider).value ?? false)) return null;
  final run = ref.watch(enrichCompleterProvider);
  if (run.genres != null) return run.waiting ? GenreWait.waiting : null;
  final (auto, mobile) = ref.watch(settingsProvider.select((s) => (s.autoEnrich, s.mobileEnrich)));
  if (!auto) return GenreWait.off;
  if (run.paused) return GenreWait.paused;
  if (ref.watch(jamProvider.select((s) => s.active))) return GenreWait.jam;
  final net = ref.watch(_networkProvider).value;
  if (net != null && !net.online) return GenreWait.offline;
  if (net != null && net.metered && !mobile) return GenreWait.metered;
  if (run.resting) return GenreWait.resting;
  if (run.running) return run.waiting ? GenreWait.waiting : GenreWait.otherFirst;
  return null;
});

/// The search runs or is already queued: nothing to ask for again.
final genreRecheckBusyProvider = Provider.autoDispose<bool>((ref) {
  final run = ref.watch(enrichCompleterProvider);
  final auto = ref.watch(settingsProvider.select((s) => s.autoEnrich));
  // A run with no song left for the genres (curiosities only) has nothing queued: a press makes it give way.
  final pending = ref.watch(genresPendingProvider).value ?? false;
  return run.genres != null || (auto && !run.paused && (run.resting || (run.running && pending)));
});

/// Asks every song, album and artist again; the labels found and the choices by hand stay.
Future<void> recheckGenres(WidgetRef ref) async {
  final completer = ref.read(enrichCompleterProvider.notifier);
  ref.read(genreEnricherProvider).forget();
  await ref.read(genrePickRepositoryProvider).reaskAll();
  fireAndLog(completer.start(), 'genres checked again');
}
