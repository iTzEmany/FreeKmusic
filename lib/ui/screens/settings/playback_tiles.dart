import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/equalizer_providers.dart';
import '../../../providers/karaoke_providers.dart' show separationServiceProvider;
import '../../../providers/settings_providers.dart';
import '../../shell/shell_nav.dart';
import 'dislikes_screen.dart';
import 'equalizer_screen.dart';

/// Only where there is an audio engine with an equalizer.
class EqualizerTile extends ConsumerWidget {
  const EqualizerTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(equalizerProvider) == null) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.equalizer_rounded),
      title: Text(context.l10n.equalizer),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => ShellNav.open<void>(context, const EqualizerScreen()),
    );
  }
}

class DislikesTile extends StatelessWidget {
  const DislikesTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    key: const ValueKey('dislikes-tile'),
    leading: const Icon(Icons.thumb_down_outlined),
    title: Text(context.l10n.dislikesTitle),
    subtitle: Text(context.l10n.dislikesTileHint),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => ShellNav.open<void>(context, const DislikesScreen()),
  );
}

/// Only where the separation service exists.
class KaraokeTile extends ConsumerWidget {
  const KaraokeTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(separationServiceProvider) == null) return const SizedBox.shrink();
    return SwitchListTile(
      key: const ValueKey('show-karaoke'),
      title: Text(context.l10n.showKaraoke),
      subtitle: Text(context.l10n.showKaraokeHint),
      value: ref.watch(settingsProvider.select((s) => s.showKaraoke)),
      onChanged: (v) => ref
          .read(settingsProvider.notifier)
          .update((c) => c.copyWith(showKaraoke: v, karaokeOn: v && c.karaokeOn)),
    );
  }
}

class RecordHistoryTile extends ConsumerWidget {
  const RecordHistoryTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
    title: Text(context.l10n.settingsRecordHistory),
    subtitle: Text(context.l10n.settingsRecordHistoryHint),
    value: ref.watch(settingsProvider.select((s) => s.recordHistory)),
    onChanged: (v) => ref.read(settingsProvider.notifier).update((c) => c.copyWith(recordHistory: v)),
  );
}

class ShowUndoTile extends ConsumerWidget {
  const ShowUndoTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
    key: const ValueKey('show-undo'),
    title: Text(context.l10n.syncSettingUndo),
    value: ref.watch(settingsProvider.select((s) => s.showUndoSnackbar)),
    onChanged: (v) => ref.read(settingsProvider.notifier).update((c) => c.copyWith(showUndoSnackbar: v)),
  );
}

class NormalizeVolumeTile extends ConsumerWidget {
  const NormalizeVolumeTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
    title: Text(context.l10n.normalizeVolume),
    subtitle: Text(context.l10n.normalizeVolumeHint),
    value: ref.watch(settingsProvider.select((s) => s.normalizeVolume)),
    onChanged: (v) => ref.read(settingsProvider.notifier).update((c) => c.copyWith(normalizeVolume: v)),
  );
}

class PauseOnZeroVolumeTile extends ConsumerWidget {
  const PauseOnZeroVolumeTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
    key: const ValueKey('pause-on-zero-volume'),
    title: Text(context.l10n.pauseOnZeroVolume),
    subtitle: Text(context.l10n.pauseOnZeroVolumeHelp),
    value: ref.watch(settingsProvider.select((s) => s.pauseOnZeroVolume)),
    onChanged: (v) => ref.read(settingsProvider.notifier).update((c) => c.copyWith(pauseOnZeroVolume: v)),
  );
}
