import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_ext.dart';
import '../settings_group.dart';
import '../../../../providers/settings_providers.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/cc_sheet.dart';
import '../../../widgets/segmented_blocks.dart';
import '../icon_follow_tile.dart';
import '../theme_tiles.dart';

List<SettingsGroup> appearanceGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final s = ref.watch(
    settingsProvider.select((c) => (blurredChrome: c.blurredChrome, fontScale: c.fontScale, compactMode: c.compactMode, reducedMotion: c.reducedMotion, spinCover: c.spinCover, playerBars: c.playerBars, language: c.language)),
  );
  final notifier = ref.read(settingsProvider.notifier);
  return [
    SettingsGroup(
      title: l.settingsAppearance,
      children: [
        const ThemeTiles(),
        SwitchListTile(
          key: const ValueKey('blurred-chrome'),
          title: Text(l.blurredChrome),
          subtitle: Text(l.blurredChromeHint),
          value: s.blurredChrome,
          onChanged: (v) =>
              notifier.update((c) => c.copyWith(blurredChrome: v)),
        ),
        const IconFollowTile(),
        ListTile(
            title: Text(l.settingsTextSize),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: CcDims.gap8),
              child: SegmentedBlocks<double>(
                items: [
                  BlockItem(
                    value: 0.9,
                    icon: Icons.text_decrease,
                    label: l.textSmall,
                  ),
                  BlockItem(
                    value: 1.0,
                    icon: Icons.text_fields,
                    label: l.textNormal,
                  ),
                  BlockItem(
                    value: 1.15,
                    icon: Icons.text_increase,
                    label: l.textLarge,
                  ),
                ],
                selected: s.fontScale,
                onChanged: (v) =>
                    notifier.update((c) => c.copyWith(fontScale: v)),
              ),
            ),
          ),
        SwitchListTile(
          title: Text(l.settingsCompact),
          value: s.compactMode,
          onChanged: (v) => notifier.update((c) => c.copyWith(compactMode: v)),
        ),
        SwitchListTile(
          title: Text(l.settingsReducedMotion),
          value: s.reducedMotion,
          onChanged: (v) =>
              notifier.update((c) => c.copyWith(reducedMotion: v)),
        ),
        SwitchListTile(
          title: Text(l.settingsSpinCover),
          subtitle: Text(l.settingsSpinCoverHint),
          value: s.spinCover,
          onChanged: (v) => notifier.update((c) => c.copyWith(spinCover: v)),
        ),
        SwitchListTile(
          title: Text(l.settingsPlayerBars),
          subtitle: Text(l.settingsPlayerBarsHint),
          value: s.playerBars,
          onChanged: (v) => notifier.update((c) => c.copyWith(playerBars: v)),
        ),
      ],
    ),
    SettingsGroup(
      title: l.settingsLanguage,
      children: [
        ListTile(
          leading: const Icon(Icons.language_rounded),
          title: Text(settingsLanguages[s.language] ?? s.language),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _pickLanguage(context, ref),
        ),
      ],
    ),
  ];
}

Future<void> _pickLanguage(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final notifier = ref.read(settingsProvider.notifier);
  final current = ref.read(settingsProvider).language;
  final picked = await showCcSheet<String>(
    context: context,
    builder: (c) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              CcDims.gap24,
              CcDims.gap16,
              CcDims.gap24,
              CcDims.gap8,
            ),
            child: Text(
              l.settingsLanguage,
              style: Theme.of(c).textTheme.titleMedium,
            ),
          ),
          for (final e in settingsLanguages.entries)
            ListTile(
              title: Text(e.value),
              trailing: e.key == current
                  ? Icon(Icons.check_rounded, color: c.cc.accent)
                  : null,
              onTap: () => Navigator.of(c).pop(e.key),
            ),
        ],
      ),
    ),
  );
  if (picked != null) notifier.update((s) => s.copyWith(language: picked));
}

