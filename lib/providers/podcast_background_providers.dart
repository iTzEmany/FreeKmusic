import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../services/notifications/desktop_hooks.dart';
import '../services/podcast/podcast_background.dart';
import 'desktop_notifier_providers.dart';
import 'podcast_providers.dart';
import 'settings_providers.dart';
import 'shuffle_plus_providers.dart' show networkProbeProvider;
import 'startup_providers.dart';

/// The daily podcast round (F-609): starts once the app has settled. Watch it once from the app root.
final podcastBackgroundProvider = Provider<PodcastBackgroundController>((ref) {
  final desktop = ref.watch(desktopNotifierProvider);
  final c = PodcastBackgroundController(
    store: ref.watch(settingsStoreProvider),
    network: ref.watch(networkProbeProvider).current,
    refresh: (staleFor, proceed) =>
        ref.read(podcastServiceProvider).refreshAll(staleFor: staleFor, proceed: proceed),
    notify: (n) async {
      // Optional: the same switch as the release notice (no key of its own).
      if (desktop == null || !ref.read(settingsStoreProvider).releasesNotify) return;
      final l = lookupAppLocalizations(Locale(ref.read(settingsProvider).language));
      await notifyNewEpisodes(desktop, l, n);
    },
  );
  ref.onDispose(c.dispose);
  ref.read(startupSettledProvider.future).then((_) => c.start());
  return c;
});

/// «Aggiorna i podcast in background» (Impostazioni > Online).
class PodcastsBackgroundOption extends Notifier<bool> {
  @override
  bool build() => ref.read(settingsStoreProvider).podcastsBackground;

  Future<void> set(bool on) {
    state = on;
    return ref.read(settingsStoreProvider).writePodcastsBackground(on);
  }
}

final podcastsBackgroundOptionProvider = NotifierProvider<PodcastsBackgroundOption, bool>(
  PodcastsBackgroundOption.new,
);
