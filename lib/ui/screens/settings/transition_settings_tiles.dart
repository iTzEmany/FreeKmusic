import 'package:material_ui/material_ui.dart';
import '../../theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import 'registry/setting_key.dart';
import '../../../providers/settings_providers.dart';
import '../../../core/audio/audio_prefs.dart' show TransitionMode;
import '../../widgets/segmented_blocks.dart';

String transitionLabel(AppLocalizations l, TransitionMode m) => switch (m) {
  TransitionMode.normal => l.transitionNormal,
  TransitionMode.gapless => l.transitionGapless,
  TransitionMode.crossfade => l.transitionCrossfade,
};

const _icons = {
  TransitionMode.normal: Icons.skip_next_rounded,
  TransitionMode.gapless: Icons.link_rounded,
  TransitionMode.crossfade: Icons.blur_linear_rounded,
};

/// «Passaggio tra i brani»: normal, gapless or crossfade, and its options.
class TransitionSettingsTiles extends StatelessWidget {
  const TransitionSettingsTiles({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      setting('R2', const TransitionModeTile()),
      setting('R3', const CrossfadeLengthTile()),
      setting('R4', const CrossfadePlainInAlbumTile()),
    ],
  );
}

class TransitionModeTile extends ConsumerWidget {
  const TransitionModeTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.swap_horiz_rounded),
          title: Text(l.transitionMode),
          subtitle: Text(l.transitionHint),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(CcDims.gap16, 0, CcDims.gap16, CcDims.gap8),
          child: SegmentedBlocks<TransitionMode>(
            items: [
              for (final m in TransitionMode.values)
                BlockItem(
                  value: m,
                  icon: _icons[m]!,
                  label: transitionLabel(l, m),
                ),
            ],
            selected: s.transition,
            onChanged: (m) => notifier.update((c) => c.copyWith(transition: m)),
          ),
        ),
      ],
    );
  }
}

/// Only with the crossfade on.
class CrossfadeLengthTile extends ConsumerWidget {
  const CrossfadeLengthTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider.select((c) => (transition: c.transition, seconds: c.crossfadeSeconds)));
    if (s.transition != TransitionMode.crossfade) return const SizedBox.shrink();
    return ListTile(
      title: Text(context.l10n.crossfadeLength(s.seconds)),
      subtitle: Slider(
        min: 2,
        max: 12,
        divisions: 10,
        value: s.seconds.toDouble(),
        label: '${s.seconds} s',
        semanticFormatterCallback: (v) => '${v.round()} s',
        onChanged: (v) => ref
            .read(settingsProvider.notifier)
            .update((c) => c.copyWith(crossfadeSeconds: v.round())),
      ),
    );
  }
}

/// Only with the crossfade on.
class CrossfadePlainInAlbumTile extends ConsumerWidget {
  const CrossfadePlainInAlbumTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(settingsProvider.select((c) => (transition: c.transition, plain: c.crossfadePlainInAlbum)));
    if (s.transition != TransitionMode.crossfade) return const SizedBox.shrink();
    return SwitchListTile(
      title: Text(l.crossfadePlainInAlbum),
      subtitle: Text(l.crossfadePlainInAlbumHint),
      value: s.plain,
      onChanged: (v) => ref
          .read(settingsProvider.notifier)
          .update((c) => c.copyWith(crossfadePlainInAlbum: v)),
    );
  }
}
