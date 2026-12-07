import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/podcast_background_providers.dart';

/// «Aggiorna i podcast in background» (Impostazioni > Online, F-609).
class PodcastBackgroundTile extends ConsumerWidget {
  const PodcastBackgroundTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return SwitchListTile(
      key: const ValueKey('podcasts-background'),
      title: Text(l.podcastsBackground),
      subtitle: Text(l.podcastsBackgroundHint),
      value: ref.watch(podcastsBackgroundOptionProvider),
      onChanged: ref.read(podcastsBackgroundOptionProvider.notifier).set,
    );
  }
}
