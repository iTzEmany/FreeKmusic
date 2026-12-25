import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../data/settings/settings_store.dart' show AppSettings;
import '../../../providers/settings_providers.dart';
import '../../../data/library/track_matcher.dart';
import 'registry/setting_key.dart';
import '../../widgets/show_msg.dart';

/// Rows of the «Avanzate» group: how sure a CSV match must be.
class AdvancedSettingsTiles extends StatelessWidget {
  const AdvancedSettingsTiles({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      setting('I2', const ImportThresholdTile(sure: true)),
      setting('I3', const ImportThresholdTile(sure: false)),
      setting('I4', const ImportThresholdsResetTile()),
    ],
  );
}

void _setThresholds(WidgetRef ref, double sure, double review) {
  ref.read(settingsProvider.notifier).update(
    (c) => c.copyWith(importThresholds: MatchThresholds(sure: sure, review: review)),
  );
}

class ImportThresholdTile extends ConsumerWidget {
  const ImportThresholdTile({super.key, required this.sure});

  final bool sure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final now = ref.watch(settingsProvider).importThresholds;
    const min = 0.30, max = 0.98;
    final value = sure ? now.sure : now.review;
    return ListTile(
      title: Text('${sure ? l.importSureThreshold : l.importReviewThreshold}, ${(value * 100).round()}%'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(sure ? l.importSureThresholdHint : l.importReviewThresholdHint),
          Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: 68,
            // The real value, not the position in 0.30-0.98 (F-1406).
            semanticFormatterCallback: (v) => '${(v * 100).round()}%',
            onChanged: (v) => _setThresholds(ref, sure ? v : now.sure, sure ? now.review : v),
          ),
        ],
      ),
    );
  }
}

class ImportThresholdsResetTile extends ConsumerWidget {
  const ImportThresholdsResetTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.restart_alt),
    title: Text(context.l10n.importThresholdsReset),
    onTap: () => _setThresholds(ref, sureThreshold, reviewThreshold),
  );
}

/// F-612: playback speed, Jam latency and karaoke level live only in their
/// sheets; this row is the one place that puts them back to the defaults.
class RememberedValuesTile extends ConsumerWidget {
  const RememberedValuesTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    const d = AppSettings();
    final s = ref.watch(settingsProvider);
    final changed = s.playbackSpeed != d.playbackSpeed ||
        s.jamLatencyMs != d.jamLatencyMs ||
        s.karaokeLevel != d.karaokeLevel;
    return ListTile(
      key: const ValueKey('reset-remembered'),
      leading: const Icon(Icons.restart_alt),
      title: Text(l.rememberedValuesReset),
      subtitle: Text(l.rememberedValuesHint),
      enabled: changed,
      onTap: () {
        ref.read(settingsProvider.notifier).update(
          (c) => c.copyWith(
            playbackSpeed: d.playbackSpeed,
            jamLatencyMs: d.jamLatencyMs,
            karaokeLevel: d.karaokeLevel,
          ),
        );
        showMsg(context, l.rememberedValuesDone);
      },
    );
  }
}
