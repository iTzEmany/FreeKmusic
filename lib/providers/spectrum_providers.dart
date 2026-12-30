import 'dart:ui' show AppLifecycleState;

import 'package:flutter/widgets.dart' show AppLifecycleListener, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/paths.dart';
import '../services/spectrum/bridge_spectrum_analyzer.dart';
import '../services/spectrum/spectrum_cache.dart';
import '../services/spectrum/spectrum_codec.dart';
import '../services/spectrum/spectrum_service.dart';
import 'database_providers.dart' show trackRepositoryProvider;
import 'import_providers.dart' show importedTrackProvider;
import 'player_streams.dart' show currentTrackProvider, isPlayingProvider;
import 'settings_providers.dart';

/// On screen, for the bars and their analysis: `inactive` is too (a desktop window
/// without focus, split screen).
bool spectrumForeground(AppLifecycleState? state) =>
    state != AppLifecycleState.hidden && state != AppLifecycleState.paused && state != AppLifecycleState.detached;

/// The analysis itself; replaced by tests.
final spectrumAnalyzerProvider = Provider<SpectrumAnalyzer>((_) => analyzeWithBridge);

final spectrumServiceProvider = Provider<SpectrumService>((ref) {
  final service = SpectrumService(
    analyze: ref.read(spectrumAnalyzerProvider),
    cache: SpectrumCache(dir: spectraDir, liveIds: ref.read(trackRepositoryProvider).allIds),
    enabled: () => ref.read(settingsProvider).playerBars,
    foreground: spectrumForeground(WidgetsBinding.instance.lifecycleState),
  );
  final life = AppLifecycleListener(onStateChange: (s) => service.setForeground(spectrumForeground(s)));
  ref.onDispose(life.dispose);
  ref.listen(settingsProvider.select((s) => s.playerBars), (_, on) {
    if (!on) service.stopWaiting();
  });
  return service;
});

final _loadedProvider = FutureProvider.autoDispose.family<SpectrumData?, int>(retry: (_, _) => null, (ref, id) {
  // Only what changes the analysis: a play count update must not ask again.
  ref.watch(
    importedTrackProvider(id).select((t) {
      final v = t.value;
      return v == null ? null : (v.path, v.kind, v.durationMs, v.sizeBytes, v.mtimeMs);
    }),
  );
  final track = ref.read(importedTrackProvider(id)).value;
  return track == null ? null : ref.read(spectrumServiceProvider).request(track);
});

/// The bars of track [id]; null = not ready, not supported, or «Barre di frequenza» off. Updates by itself when the analysis ends.
final spectrumProvider = Provider.autoDispose.family<SpectrumData?, int>((ref, id) {
  if (!ref.watch(settingsProvider.select((s) => s.playerBars))) return null;
  return ref.watch(_loadedProvider(id)).value;
});

/// Where the analysis of a track is. [running] also covers its turn in the
/// queue; [waiting]: it gave its turn away, and nothing is being made for it.
enum SpectrumStatus { running, ready, failed, notApplicable, waiting }

/// The state behind [spectrumProvider]: only [SpectrumStatus.running] may animate anything.
final spectrumStatusProvider = Provider.autoDispose.family<SpectrumStatus, int>((ref, id) {
  // Negative ids are streamed queue entries: no file to read.
  if (id <= 0 || !ref.watch(settingsProvider.select((s) => s.playerBars))) return SpectrumStatus.notApplicable;
  final loaded = ref.watch(_loadedProvider(id));
  if (loaded.value != null) return SpectrumStatus.ready;
  if (loaded.isLoading) return SpectrumStatus.running;
  if (loaded.hasError) return SpectrumStatus.failed;
  final track = ref.read(importedTrackProvider(id)).value;
  if (track == null || !spectrumSupports(track)) return SpectrumStatus.notApplicable;
  return ref.read(spectrumServiceProvider).hasFailed(id) ? SpectrumStatus.failed : SpectrumStatus.waiting;
});

/// Analyzes a track on its first listen, player closed too (D-1095): whatever
/// starts playing is asked for. Watched once by the app; nothing but the switch is read while it is off.
final spectrumWarmupProvider = Provider<void>((ref) {
  if (!ref.watch(settingsProvider.select((s) => s.playerBars))) return;
  if (!ref.watch(isPlayingProvider.select((p) => p.value ?? false))) return;
  final id = ref.watch(currentTrackProvider.select((t) => t.value?.id));
  // Negative ids are streamed queue entries: no file to read.
  if (id != null && id > 0) ref.listen(spectrumProvider(id), (_, _) {});
});
