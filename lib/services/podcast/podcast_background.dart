import 'dart:async' show Timer;

import '../../core/app_log.dart';
import '../../core/network_kind.dart';
import '../../data/settings/settings_store.dart';
import 'podcast_service.dart';

/// A podcast not read for this long is read again by the background round.
const kPodcastCheckEvery = Duration(hours: 24);

/// Reads the followed podcasts about once a day, next to the release check (F-609, D-874): [startDelay] after
/// start, then every [every] it looks whether a round is allowed. A podcast checked less than a day ago (by
/// hand too) is skipped, so a failing feed is retried every [every], never in a loop.
///
/// Mobile data: no exception of its own (podcasts are not suggestions, releases or enrichment), so a metered
/// network needs the general «Usa i dati mobili» (D-863) and otherwise the round waits for Wi-Fi.
class PodcastBackgroundController {
  PodcastBackgroundController({
    required this.store,
    required this.network,
    required this.refresh,
    required this.notify,
    this.startDelay = const Duration(minutes: 2),
    this.every = const Duration(hours: 1),
  });

  final SettingsStore store;
  final Future<NetworkKind> Function() network;
  final Future<RefreshReport> Function(Duration staleFor) refresh;

  /// Told how many episodes are new (only when above zero).
  final Future<void> Function(int count) notify;
  final Duration startDelay, every;

  Timer? _first, _periodic;
  var _running = false, _disposed = false;

  void start() {
    if (_disposed || _first != null || _periodic != null) return;
    _first = Timer(startDelay, () {
      _periodic = Timer.periodic(every, (_) => tick().ignore());
      tick().ignore();
    });
  }

  /// One look (never throws): reads what is due when allowed. Returns the new episodes, null when it did not run.
  Future<int?> tick() async {
    if (_disposed || _running || !store.podcastsBackground) return null;
    _running = true;
    try {
      final net = await network();
      if (_disposed || !net.online || (net.metered && !store.podcastsOnMobile)) return null;
      final report = await refresh(kPodcastCheckEvery);
      final added = report.added.values.fold(0, (a, b) => a + b);
      if (added > 0) await notify(added);
      return added;
    } on Object catch (e, st) {
      AppLog.w('podcast background round failed', e, st);
      return null;
    } finally {
      _running = false;
    }
  }

  void dispose() {
    _disposed = true;
    _first?.cancel();
    _periodic?.cancel();
  }
}
