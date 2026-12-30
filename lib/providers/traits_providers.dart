import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/fire_and_log.dart';
import '../core/platform.dart';
import '../data/repositories/track_traits_repository.dart';
import '../services/tags/metadata_god_init.dart';
import '../services/traits/bridge_traits.dart';
import '../services/traits/language_refresh.dart';
import '../services/traits/traits_runner.dart';
import 'database_providers.dart';
import 'startup_providers.dart' show startupSettledProvider;
import 'user_activity_provider.dart';

export '../data/repositories/track_traits_repository.dart' show MeasureProgress, TraitSource, TrackTraits;
export '../services/traits/traits_runner.dart' show TraitsRunnerState;

final trackTraitsRepositoryProvider = Provider<TrackTraitsRepository>(
  (ref) => TrackTraitsRepository(ref.watch(databaseProvider)),
);

/// Android: the charger (`codecore/power`); a computer counts as always charging.
final chargingProvider = Provider<Stream<bool>>(
  (ref) => isAndroid
      ? const EventChannel('codecore/power').receiveBroadcastStream().map((e) => e == true)
      : Stream.value(true),
);

/// «Misura ora» ([measureNow]), «Pausa» ([pause]) and what the measuring is doing.
final traitsRunnerProvider = NotifierProvider<TraitsRunnerNotifier, TraitsRunnerState>(TraitsRunnerNotifier.new);

class TraitsRunnerNotifier extends Notifier<TraitsRunnerState> {
  TraitsRunner? _runner;
  UserActivity? _activity;

  // Made on first use: the activity list watches this provider and must not open the database.
  TraitsRunner get _lazy => _runner ??= TraitsRunner(
    repository: ref.read(trackTraitsRepositoryProvider),
    measure: measureWithBridge,
    prepare: ensureMetadataGod,
    charging: ref.read(chargingProvider),
    idle: () => _activity?.idleFor(TraitsRunner.idleSpan) ?? false,
    onState: (s) => state = s,
  );

  @override
  TraitsRunnerState build() {
    ref.onDispose(() {
      final r = _runner;
      _runner = null;
      if (r != null) fireAndLog(r.dispose(), 'measure dispose');
    });
    return (running: false, manual: false, paused: false);
  }

  /// [activity] is given, not watched here: it listens to the activity list, which watches this.
  void start(UserActivity activity) {
    _activity = activity;
    _lazy.start();
  }

  void poke() => _runner?.poke();

  void measureNow() => _lazy
    ..measureNow()
    ..start();

  void pause() => _lazy.pause();
}

/// «800 di 2400», unreadable and unsupported songs.
final measureProgressProvider = StreamProvider<MeasureProgress>(
  (ref) => ref.watch(trackTraitsRepositoryProvider).watchProgress(),
);

/// Effective tempo, level, voice and languages of a song.
final trackTraitsProvider = StreamProvider.autoDispose.family<TrackTraits, int>(
  (ref, id) => ref.watch(trackTraitsRepositoryProvider).watchTraits(id),
);

/// Once the app has settled, then each time the songs are written: the languages of the changed texts and the
/// measuring rules. Watched from the app's root.
final traitsStartProvider = Provider<void>((ref) {
  final activity = ref.watch(userActivityProvider);
  var disposed = false, running = false, again = false;
  StreamSubscription<Object?>? changes;
  Timer? soon;
  ref.onDispose(() {
    disposed = true;
    soon?.cancel();
    changes?.cancel();
  });

  Future<void> languages() async {
    again = true;
    if (running) return;
    running = true;
    try {
      final repository = ref.read(trackTraitsRepositoryProvider);
      while (again && !disposed) {
        again = false;
        final n = await refreshLanguages(repository, languagesWithBridge, cancelled: () => disposed);
        if (n > 0) AppLog.d('languages: $n songs read');
      }
    } on Object catch (e, st) {
      AppLog.w('languages not read, will carry on at the next change', e, st);
    } finally {
      running = false;
    }
  }

  ref.read(startupSettledProvider.future).then((_) {
    if (disposed) return;
    final db = ref.read(databaseProvider);
    final runner = ref.read(traitsRunnerProvider.notifier);
    // Only `tracks`: the measuring and the languages write `track_traits`, never this.
    changes = db.tableUpdates(TableUpdateQuery.onTable(db.tracks)).listen((_) {
      soon ??= Timer(const Duration(seconds: 1), () {
        soon = null;
        runner.poke();
        fireAndLog(languages(), 'languages');
      });
    });
    runner.start(activity);
    fireAndLog(languages(), 'languages');
  });
});
