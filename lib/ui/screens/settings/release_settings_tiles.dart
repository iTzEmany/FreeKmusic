import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/releases_providers.dart';

class ReleaseTopArtistsTile extends ConsumerWidget {
  const ReleaseTopArtistsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
    key: const ValueKey('releases-top-artists'),
    title: Text(context.l10n.releasesTopArtists),
    subtitle: Text(context.l10n.releasesTopArtistsHint),
    value: ref.watch(releaseOptionsProvider).topArtists,
    onChanged: ref.read(releaseOptionsProvider.notifier).setTopArtists,
  );
}

class ReleaseNotifyTile extends ConsumerWidget {
  const ReleaseNotifyTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
    key: const ValueKey('releases-notify'),
    title: Text(context.l10n.releasesNotify),
    subtitle: Text(context.l10n.releasesNotifyHint),
    value: ref.watch(releaseOptionsProvider).notify,
    onChanged: ref.read(releaseOptionsProvider.notifier).setNotify,
  );
}
