import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/radio_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../services/radio/radio_browser_client.dart';
import '../../../services/radio/regions.dart';
import '../../../services/radio/country_names.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/async_body.dart';

/// Country and region for «Vicino a me». Nothing about the user's position is
/// asked: they are picked by hand.
class RadioRegionSheet extends ConsumerStatefulWidget {
  const RadioRegionSheet({super.key, this.country = false});

  /// Opened to change the country only: it closes once one is chosen.
  final bool country;

  static Future<void> show(BuildContext context, {bool country = false}) => showCcSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.8,
      child: RadioRegionSheet(country: country),
    ),
  );

  @override
  ConsumerState<RadioRegionSheet> createState() => _RadioRegionSheetState();
}

class _RadioRegionSheetState extends ConsumerState<RadioRegionSheet> {
  late bool _pickingCountry = widget.country;

  void _chooseRegion(RadioRegion r) {
    ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(radioRegion: r.id));
    Navigator.of(context).pop();
  }

  void _chooseCountry(RadioCountry c) {
    // The regions are the old country's: the choice starts again.
    ref
        .read(settingsProvider.notifier)
        // The same country again keeps the region.
        .update((s) => c.code == ref.read(radioCountryProvider) ? s : s.copyWith(radioCountry: c.code, radioRegion: ''));
    if (widget.country) {
      Navigator.of(context).pop();
    } else {
      setState(() => _pickingCountry = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final code = ref.watch(radioCountryProvider);
    final countries = ref.watch(radioCountriesProvider);
    final countryName = countryNameIn(
      code,
      Localizations.localeOf(context).languageCode,
      countries.value
              ?.where((c) => c.code == code)
              .map((c) => c.name)
              .firstOrNull ??
          code,
    );
    final selected = ref.watch(settingsProvider.select((s) => s.radioRegion));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            CcDims.margin,
            0,
            CcDims.margin,
            CcDims.gap4,
          ),
          child: Text(
            _pickingCountry ? l.radioChooseCountry : l.radioChooseRegion,
            style: theme.titleMedium,
          ),
        ),
        if (!_pickingCountry)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
            child: Text(
              l.radioRegionHint,
              style: theme.bodySmall?.copyWith(color: cc.textMuted),
            ),
          ),
        const SizedBox(height: CcDims.gap8),
        if (!_pickingCountry)
          ListTile(
            key: const ValueKey('radio-country'),
            leading: const Icon(Icons.public_rounded),
            title: Text(l.radioCountryChip(countryName)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => setState(() => _pickingCountry = true),
          ),
        Expanded(
          child: _pickingCountry
              ? _countryList(countries)
              : _regionList(selected),
        ),
      ],
    );
  }

  Widget _countryList(AsyncValue<List<RadioCountry>> countries) =>
      AsyncBody(
        value: countries,
        errorMessage: context.l10n.radioLoadFailed,
        data: (list) {
          final lang = Localizations.localeOf(context).languageCode;
          final sorted = [...list]
            ..sort((a, b) => b.stationCount.compareTo(a.stationCount));
          return ListView.builder(
            itemCount: sorted.length,
            itemBuilder: (_, i) => ListTile(
              title: Text(countryNameIn(sorted[i].code, lang, sorted[i].name)),
              trailing: Text('${sorted[i].stationCount}'),
              onTap: () => _chooseCountry(sorted[i]),
            ),
          );
        },
      );

  Widget _regionList(String selected) {
    final regions = ref.watch(radioRegionsProvider);
    return AsyncBody(
      value: regions,
      errorMessage: context.l10n.radioLoadFailed,
      data: (list) => ListView.builder(
        itemCount: list.length,
        itemBuilder: (_, i) => ListTile(
          key: ValueKey('region-${list[i].id}'),
          title: Text(list[i].label),
          trailing: list[i].id == selected
              ? Icon(Icons.check_rounded, color: context.cc.accent)
              : null,
          onTap: () => _chooseRegion(list[i]),
        ),
      ),
    );
  }
}
