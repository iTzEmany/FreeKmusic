import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../../core/online/yt_types.dart' show AudioQuality;
import 'settings_choice_sheet.dart';
import 'settings_value_tile.dart';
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
    return SettingsValueTile(
      title: l.qualityStream,
      value: audioQualityLabel(l, value),
      onTap: () async {
        final q = await showSettingsChoice<AudioQuality>(
          context,
          title: l.qualityStream,
          current: value,
          options: [for (final q in AudioQuality.values) (value: q, label: audioQualityLabel(l, q), hint: null)],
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
    title: Text(context.l10n.freeSpaceTitle),
    subtitle: Text(context.l10n.freeSpaceHint),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FreeSpaceScreen())),
  );
}
