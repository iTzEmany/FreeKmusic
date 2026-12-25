import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../../core/online/yt_types.dart' show AudioQuality;
import '../../widgets/choice_dialog.dart';
import '../memory/free_space_screen.dart';

String audioQualityLabel(AppLocalizations l, AudioQuality q) => switch (q) {
  AudioQuality.high => l.qualityHigh,
  AudioQuality.medium => l.qualityMedium,
  AudioQuality.low => l.qualityLow,
};

/// D-580: «Qualità streaming».
class QualityTile extends ConsumerWidget {
  const QualityTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(settingsProvider.select((s) => s.streamQuality));
    return ListTile(
      leading: const Icon(Icons.wifi_tethering),
      title: Text(l.qualityStream),
      subtitle: Text(audioQualityLabel(l, value)),
      onTap: () async {
        final q = await showChoiceDialog<AudioQuality>(
          context,
          title: l.qualityStream,
          current: value,
          options: [for (final q in AudioQuality.values) (value: q, label: audioQualityLabel(l, q))],
        );
        if (q == null || q == value) return;
        ref.read(settingsProvider.notifier).update((s) => s.copyWith(streamQuality: q));
      },
    );
  }
}

/// D-581: opens «Libera spazio».
class FreeSpaceTile extends StatelessWidget {
  const FreeSpaceTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.cleaning_services_outlined),
    title: Text(context.l10n.freeSpaceTitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FreeSpaceScreen())),
  );
}
