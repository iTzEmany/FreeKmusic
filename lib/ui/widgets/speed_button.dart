import 'cc_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/platform.dart' show isDesktop;
import '../../l10n/l10n_ext.dart';
import '../../providers/settings_providers.dart';
import '../theme/tokens.dart';

const playbackSpeeds = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

/// «1,5×»: the number in the user's language.
String formatSpeed(BuildContext context, double v) =>
    '${NumberFormat('0.##', Localizations.localeOf(context).toString()).format(v)}×';

/// Chip with the current speed (highlighted when not 1×); opens the choices.
class SpeedButton extends ConsumerWidget {
  const SpeedButton({super.key, this.minTarget = 0, this.big = false});

  /// Smallest tap target (dp) when the chip sits among icon buttons; 0 = the default (48 on a phone).
  final double minTarget;

  /// The episode player puts the speed in view: a taller pill with its gauge.
  final bool big;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cc = context.cc;
    final speed = ref.watch(settingsProvider.select((s) => s.playbackSpeed));
    final changed = speed != 1.0;
    // Desktop floor 36 px (D-720); a phone 48 dp (D-877: the chip looks the same, the hit area grows).
    final target = minTarget > 0 ? minTarget : (isDesktop ? 36.0 : kMinInteractiveDimension);
    return Tooltip(
      message: context.l10n.playbackSpeed,
      child: InkWell(
        borderRadius: BorderRadius.circular(CcDims.rSheet),
        onTap: () => SpeedSheet.show(context),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: target, minHeight: target),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              constraints: big ? const BoxConstraints(minHeight: CcDims.gap48) : null,
              padding: big
                  ? const EdgeInsets.symmetric(horizontal: CcDims.gap16)
                  : const EdgeInsets.symmetric(horizontal: CcDims.gap10, vertical: CcDims.gap4),
              decoration: BoxDecoration(
                color: changed ? cc.accent.withValues(alpha: 0.18) : (big ? cc.text.withValues(alpha: 0.09) : cc.surface2),
                borderRadius: BorderRadius.circular(big ? CcDims.rPill : CcDims.rSheet),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: CcDims.gap8,
                children: [
                  if (big) Icon(Icons.speed_rounded, size: 20, color: changed ? cc.accent : cc.text),
                  Text(
                    formatSpeed(context, speed),
                    style: (big ? Theme.of(context).textTheme.titleSmall : Theme.of(context).textTheme.labelMedium)?.copyWith(
                      color: changed ? cc.accent : (big ? cc.text : cc.textMuted),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SpeedSheet extends ConsumerWidget {
  const SpeedSheet({super.key});

  static Future<void> show(BuildContext context) => showCcSheet<void>(
        context: context,
        builder: (_) => const SpeedSheet(),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final current = ref.watch(settingsProvider.select((s) => s.playbackSpeed));
    void pick(double v) {
      ref
          .read(settingsProvider.notifier)
          .update((c) => c.copyWith(playbackSpeed: v));
      Navigator.of(context).pop();
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            CcDims.margin, 0, CcDims.margin, CcDims.margin),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.playbackSpeed, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: CcDims.gap12),
            Wrap(
              spacing: CcDims.gap8,
              runSpacing: CcDims.gap8,
              children: [
                for (final v in playbackSpeeds)
                  ChoiceChip(
                    label: Text(formatSpeed(context, v)),
                    selected: v == current,
                    onSelected: (_) => pick(v),
                  ),
              ],
            ),
            const SizedBox(height: CcDims.gap12),
            Text(l.playbackSpeedHint,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: context.cc.textMuted)),
          ],
        ),
      ),
    );
  }
}
