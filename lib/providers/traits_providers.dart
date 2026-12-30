import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/daylist/daylist_filters.dart' show SongSound;
import '../core/fire_and_log.dart';
import '../core/platform.dart';
import '../data/manual_traits.dart';
import '../data/repositories/track_traits_repository.dart';
import '../services/tags/metadata_god_init.dart';
import '../services/traits/bridge_traits.dart';
import '../services/traits/traits_runner.dart';
import 'database_providers.dart';

export '../core/song_languages.dart';
export '../data/manual_traits.dart' show ManualEdit, checkManual;
export '../data/repositories/track_traits_repository.dart' show MeasureProgress, TraitSource, TrackTraits;
export '../services/traits/traits_runner.dart' show TraitsRunnerState;

final trackTraitsRepositoryProvider = Provider<TrackTraitsRepository>(
  (ref) => TrackTraitsRepository(ref.watch(databaseProvider)),
);

/// The hand corrections (R-434): what the sheet shows and what it writes.
class TraitsOps {
  TraitsOps(this._repository);

  final TrackTraitsRepository _repository;

  /// Effective values of the library songs, to tell whether a selection agrees.
  Future<Map<int, SongSound>> sounds() => _repository.allSounds();

  Future<void> edit(Iterable<int> ids, ManualEdit edit) =>
      _repository.editManual(ids, edit, now: DateTime.now().millisecondsSinceEpoch);
}

final traitsOpsProvider = Provider<TraitsOps>((ref) => TraitsOps(ref.watch(trackTraitsRepositoryProvider)));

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
  bool Function()? _idle;

  // Made on first use: the activity list watches this provider and must not open the database.
  TraitsRunner get _lazy => _runner ??= TraitsRunner(
    repository: ref.read(trackTraitsRepositoryProvider),
    measure: measureWithBridge,
    prepare: ensureMetadataGod,
    charging: ref.read(chargingProvider),
    idle: () => _idle?.call() ?? false,
    onState: (s) => state = s,
    onUnreachable: (n) => ref.read(unreachableSongsProvider.notifier).set(n),
  );

  @override
  TraitsRunnerState build() {
    ref.onDispose(() {
      final r = _runner;
      _runner = null;
      if (r != null) fireAndLog(r.dispose(), 'measure dispose');
    });
    return (running: false, manual: false, paused: false, waiting: false);
  }

  /// [idle] is given, not watched here: the user's activity listens to the activity list, which watches this.
  void start(bool Function() idle) {
    _idle = idle;
    _lazy.start();
  }

  void poke() => _runner?.poke();

  void recheck() => _runner?.recheck();

  void measureNow() => _lazy
    ..measureNow()
    ..start();

  void pause() => _lazy.pause();
}

/// Songs left only because their files cannot be reached now.
final unreachableSongsProvider = NotifierProvider<UnreachableSongs, int>(UnreachableSongs.new);

class UnreachableSongs extends Notifier<int> {
  @override
  int build() => 0;

  void set(int count) => state = count;
}

/// «800 di 2400», unreadable and unsupported songs.
final measureProgressProvider = StreamProvider<MeasureProgress>(
  (ref) => ref.watch(trackTraitsRepositoryProvider).watchProgress(),
);

/// Effective tempo, level, voice and languages of a song.
final trackTraitsProvider = StreamProvider.autoDispose.family<TrackTraits, int>(
  (ref, id) => ref.watch(trackTraitsRepositoryProvider).watchTraits(id),
);
