import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/settings/settings_store.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/releases_providers.dart';
import '../../../providers/settings_providers.dart';
import 'settings_group.dart';
import '../../theme/tokens.dart';

/// Settings > Network: the one «Usa i dati mobili» switch and, under it, the per-feature «Anche con i dati mobili»
/// exceptions (D-863, D-888). The exceptions only work with the main switch off, so with it on they are greyed out.
List<SettingsGroup> mobileDataGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final s = ref.watch(settingsProvider);
  final notifier = ref.read(settingsProvider.notifier);
  Future<void> set(AppSettings Function(AppSettings) f) async {
    notifier.update(f);
    await notifier.flush(); // the controller reads the stored value
    // A release round already running must stop when its permission goes away.
    await ref.read(releaseCheckControllerProvider).optionsChanged();
  }

  Widget exception(Key key, String title, String hint, bool value, AppSettings Function(AppSettings, bool) write) =>
      SwitchListTile(
        key: key,
        title: Text(title),
        subtitle: Text(hint),
        value: value,
        onChanged: s.mobileData ? null : (v) => set((c) => write(c, v)),
      );

  return [
    SettingsGroup(
      title: l.mobileDataSection,
      children: [
        SwitchListTile(
          key: const ValueKey('mobile-data'),
          secondary: const Icon(Icons.network_cell_outlined),
          title: Text(l.mobileDataTitle),
          subtitle: Text(s.mobileData ? l.mobileDataOnHint : l.mobileDataOffHint),
          value: s.mobileData,
          onChanged: (v) => set((c) => c.copyWith(mobileData: v)),
        ),
        // The sentence says every job waits, so it only shows when no exception lets one through.
        if (!s.mobileData && !s.mobileDataPrefetch && !s.mobileDataEnrich && !s.mobileDataSuggestions && !s.mobileDataReleases)
          ListTile(
            key: const ValueKey('mobile-data-why'),
            dense: true,
            title: Text(l.mobileDataWhyWaiting),
          ),
      ],
    ),
    SettingsGroup(
      title: l.mobileDataExceptions,
      children: [
        exception(const ValueKey('mobile-data-prefetch'), l.mobileDataPrefetch, l.mobileDataPrefetchHint,
            s.mobileDataPrefetch, (c, v) => c.copyWith(mobileDataPrefetch: v)),
        exception(const ValueKey('mobile-data-enrich'), l.mobileDataEnrich, l.mobileDataEnrichHint,
            s.mobileDataEnrich, (c, v) => c.copyWith(mobileDataEnrich: v)),
        exception(const ValueKey('mobile-data-suggestions'), l.mobileDataSuggestions, l.mobileDataSuggestionsHint,
            s.mobileDataSuggestions, (c, v) => c.copyWith(mobileDataSuggestions: v)),
        exception(const ValueKey('mobile-data-releases'), l.mobileDataReleases, l.mobileDataReleasesHint,
            s.mobileDataReleases, (c, v) => c.copyWith(mobileDataReleases: v)),
        Padding(
          padding: const EdgeInsets.all(CcDims.gap16),
          child: Text(
            s.mobileData ? l.mobileDataNoteLocked : l.mobileDataNoteFree,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
  ];
}
