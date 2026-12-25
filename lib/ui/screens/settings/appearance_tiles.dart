import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/settings/settings_store.dart' show AppSettings;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/segmented_blocks.dart';
import 'settings_group.dart';

class _Switch extends ConsumerWidget {
  const _Switch({super.key, required this.title, this.hint, required this.value, required this.write, this.offReason});

  final String title;
  final String? hint;

  /// Not null: the row is off for this reason; the saved value stays.
  final String? offReason;
  final bool Function(AppSettings) value;
  final AppSettings Function(AppSettings, bool) write;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(settingsProvider.select(value));
    final sub = offReason ?? hint;
    return SwitchListTile(
      title: Text(title),
      subtitle: sub == null ? null : Text(sub),
      value: offReason == null && on,
      onChanged: offReason == null ? (v) => ref.read(settingsProvider.notifier).update((c) => write(c, v)) : null,
    );
  }
}

class BlurredChromeTile extends StatelessWidget {
  const BlurredChromeTile({super.key});

  @override
  Widget build(BuildContext context) => _Switch(
    key: const ValueKey('blurred-chrome'),
    title: context.l10n.blurredChrome,
    hint: context.l10n.blurredChromeHint,
    value: (s) => s.blurredChrome,
    write: (c, v) => c.copyWith(blurredChrome: v),
  );
}

class CompactModeTile extends StatelessWidget {
  const CompactModeTile({super.key});

  @override
  Widget build(BuildContext context) => _Switch(
    title: context.l10n.settingsCompact,
    hint: context.l10n.settingsCompactHint,
    value: (s) => s.compactMode,
    write: (c, v) => c.copyWith(compactMode: v),
  );
}

class ReducedMotionTile extends StatelessWidget {
  const ReducedMotionTile({super.key});

  @override
  Widget build(BuildContext context) => _Switch(
    title: context.l10n.settingsReducedMotion,
    hint: context.l10n.settingsReducedMotionHint,
    value: (s) => s.reducedMotion,
    write: (c, v) => c.copyWith(reducedMotion: v),
  );
}

class SpinCoverTile extends ConsumerWidget {
  const SpinCoverTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Switch(
    title: context.l10n.settingsSpinCover,
    hint: context.l10n.settingsSpinCoverHint,
    offReason: ref.watch(settingsProvider.select((s) => s.reducedMotion)) ? context.l10n.settingsSpinCoverReduced : null,
    value: (s) => s.spinCover,
    write: (c, v) => c.copyWith(spinCover: v),
  );
}

class PlayerBarsTile extends StatelessWidget {
  const PlayerBarsTile({super.key});

  @override
  Widget build(BuildContext context) => _Switch(
    title: context.l10n.settingsPlayerBars,
    hint: context.l10n.settingsPlayerBarsHint,
    value: (s) => s.playerBars,
    write: (c, v) => c.copyWith(playerBars: v),
  );
}

class TextSizeTile extends ConsumerWidget {
  const TextSizeTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return ListTile(
      title: Text(l.settingsTextSize),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: CcDims.gap8),
        child: SegmentedBlocks<double>(
          items: [
            BlockItem(value: 0.9, icon: Icons.text_decrease, label: l.textSmall),
            BlockItem(value: 1.0, icon: Icons.text_fields, label: l.textNormal),
            BlockItem(value: 1.15, icon: Icons.text_increase, label: l.textLarge),
          ],
          selected: ref.watch(settingsProvider.select((s) => s.fontScale)),
          onChanged: (v) => ref.read(settingsProvider.notifier).update((c) => c.copyWith(fontScale: v)),
        ),
      ),
    );
  }
}

class LanguageTile extends ConsumerWidget {
  const LanguageTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(settingsProvider.select((s) => s.language));
    return ListTile(
      leading: const Icon(Icons.language_rounded),
      title: Text(settingsLanguages[language] ?? language),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => _pickLanguage(context, ref),
    );
  }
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
