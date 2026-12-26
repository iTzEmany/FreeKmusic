import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../../services/radio/country_names.dart' show countryNameIn;
import '../../widgets/cc_sheet.dart';
import 'settings_value_tile.dart';

/// Countries of Apple's feed offered for the Top 20 (D-614); Deezer's chart follows the IP.
const kChartCountries = [
  'IT', 'US', 'GB', 'DE', 'FR', 'ES', 'PT', 'BR', 'CH', 'AT',
  'NL', 'BE', 'IE', 'CA', 'AU', 'MX', 'AR', 'SE', 'PL', 'JP',
];

/// The sheet of «Paese delle classifiche»: the first row (empty) or one country.
/// By default it reads and saves `chartCountry` (Settings, Top 100); [value] and
/// [onChanged] give it another setting, with [emptyLabel] for its first row.
void showChartCountrySheet(
  BuildContext context,
  WidgetRef ref, {
  String? value,
  ValueChanged<String>? onChanged,
  String? emptyLabel,
}) {
  final l = context.l10n;
  final lang = Localizations.localeOf(context).languageCode;
  final chosen = value ?? ref.read(settingsProvider).chartCountry;
  final settings = ref.read(settingsProvider.notifier);
  final set = onChanged ?? (String c) => settings.update((s) => s.copyWith(chartCountry: c));
  showCcActionSheet<String>(
    context: context,
    title: l.chartCountryTitle,
    groups: [
      [
        CcAction(
          icon: Icons.auto_mode_rounded,
          label: emptyLabel ?? l.chartCountryAuto,
          selected: chosen.isEmpty,
          onTap: () => set(''),
        ),
        for (final c in kChartCountries)
          CcAction(
            icon: Icons.public_rounded,
            label: countryNameIn(c, lang, c),
            selected: chosen == c,
            onTap: () => set(c),
          ),
      ],
    ],
  );
}

/// «Paese delle classifiche»: automatic (device region) or one country.
class ChartCountryTile extends ConsumerWidget {
  const ChartCountryTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final chosen = ref.watch(settingsProvider.select((s) => s.chartCountry));
    return SettingsValueTile(
      key: const ValueKey('chart-country'),
      title: l.chartCountryTitle,
      value: chosen.isEmpty ? l.chartCountryAuto : countryNameIn(chosen, lang, chosen),
      onTap: () => showChartCountrySheet(context, ref),
    );
  }
}
