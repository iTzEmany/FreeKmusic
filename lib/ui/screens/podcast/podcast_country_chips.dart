import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/podcast_discover_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../services/radio/country_names.dart' show countryNameIn;
import '../../theme/tokens.dart';
import '../../widgets/shelf_scroller.dart';
import '../settings/chart_country_tile.dart' show showChartCountrySheet;

/// «Nel mondo», the device's country, US, GB, the chosen one and «Altri paesi…».
/// One row that scrolls; at large text they wrap.
class PodcastCountryChips extends ConsumerWidget {
  const PodcastCountryChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final chosen = ref.watch(settingsProvider.select((s) => s.podcastChartCountry));
    void pick(String c) => ref.read(settingsProvider.notifier).update((s) => s.copyWith(podcastChartCountry: c));
    final device = ref.watch(deviceCountryProvider).toUpperCase();
    final codes = {'', device, 'US', 'GB', chosen.toUpperCase()};
    final chips = [
      for (final c in codes)
        ChoiceChip(
          key: ValueKey('podcast-country-${c.isEmpty ? 'world' : c}'),
          label: Text(c.isEmpty ? l.podcastWorld : countryNameIn(c, lang, c)),
          selected: chosen.toUpperCase() == c,
          onSelected: (_) => pick(c),
        ),
      ActionChip(
        key: const ValueKey('podcast-country-more'),
        label: Text(l.podcastMoreCountries),
        onPressed: () => showChartCountrySheet(context, ref, value: chosen, onChanged: pick, emptyLabel: l.podcastWorld),
      ),
    ];
    if (MediaQuery.textScalerOf(context).scale(1) >= 1.5) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
        child: Wrap(spacing: CcDims.gap8, runSpacing: CcDims.gap4, children: chips),
      );
    }
    return ShelfScroller(
      builder: (_, controller) => SingleChildScrollView(
        controller: controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
        child: Row(spacing: CcDims.gap8, children: chips),
      ),
    );
  }
}
