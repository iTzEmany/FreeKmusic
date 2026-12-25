import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/settings/settings_store.dart';
import '../../../l10n/l10n_ext.dart';
import 'registry/setting_key.dart';
import '../../../providers/releases_providers.dart';
import '../../../providers/settings_providers.dart';
import 'settings_group.dart';
import '../../theme/tokens.dart';

/// Settings > Network: the one «Usa i dati mobili» switch and, under it, the per-feature «Anche con i dati mobili»
/// exceptions (D-863, D-888). The exceptions only work with the main switch off, so with it on they are greyed out.
List<SettingsGroup> mobileDataGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final on = ref.watch(settingsProvider).mobileData;
  return [
    SettingsGroup(title: l.mobileDataSection, children: [setting('N1', const MobileDataTile())]),
    SettingsGroup(
      title: l.mobileDataExceptions,
      children: [
        setting('N2', const MobileDataExceptionTile(MobileDataException.prefetch)),
        setting('N3', const MobileDataExceptionTile(MobileDataException.enrich)),
        setting('N4', const MobileDataExceptionTile(MobileDataException.suggestions)),
        setting('N5', const MobileDataExceptionTile(MobileDataException.releases)),
        Padding(
          padding: const EdgeInsets.all(CcDims.gap16),
          child: Text(
            on ? l.mobileDataNoteLocked : l.mobileDataNoteFree,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
  ];
}

Future<void> _set(WidgetRef ref, AppSettings Function(AppSettings) f) async {
  final notifier = ref.read(settingsProvider.notifier);
  final releases = ref.read(releaseCheckControllerProvider);
  notifier.update(f);
  await notifier.flush(); // the controller reads the stored value
  // A release round already running must stop when its permission goes away.
  await releases.optionsChanged();
}

class MobileDataTile extends ConsumerWidget {
  const MobileDataTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(settingsProvider);
    return Column(
      children: [
        SwitchListTile(
          key: const ValueKey('mobile-data'),
          secondary: const Icon(Icons.network_cell_outlined),
          title: Text(l.mobileDataTitle),
          subtitle: Text(s.mobileData ? l.mobileDataOnHint : l.mobileDataOffHint),
          value: s.mobileData,
          onChanged: (v) => _set(ref, (c) => c.copyWith(mobileData: v)),
        ),
        // The sentence says every job waits, so it only shows when no exception lets one through.
        if (!s.mobileData && !s.mobileDataPrefetch && !s.mobileDataEnrich && !s.mobileDataSuggestions && !s.mobileDataReleases)
          ListTile(
            key: const ValueKey('mobile-data-why'),
            dense: true,
            title: Text(l.mobileDataWhyWaiting),
          ),
      ],
    );
  }
}

enum MobileDataException { prefetch, enrich, suggestions, releases }

class MobileDataExceptionTile extends ConsumerWidget {
  const MobileDataExceptionTile(this.kind, {super.key});

  final MobileDataException kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(settingsProvider);
    final (title, hint, value, write) = switch (kind) {
      MobileDataException.prefetch => (l.mobileDataPrefetch, l.mobileDataPrefetchHint, s.mobileDataPrefetch,
          (AppSettings c, bool v) => c.copyWith(mobileDataPrefetch: v)),
      MobileDataException.enrich => (l.mobileDataEnrich, l.mobileDataEnrichHint, s.mobileDataEnrich,
          (AppSettings c, bool v) => c.copyWith(mobileDataEnrich: v)),
      MobileDataException.suggestions => (l.mobileDataSuggestions, l.mobileDataSuggestionsHint, s.mobileDataSuggestions,
          (AppSettings c, bool v) => c.copyWith(mobileDataSuggestions: v)),
      MobileDataException.releases => (l.mobileDataReleases, l.mobileDataReleasesHint, s.mobileDataReleases,
          (AppSettings c, bool v) => c.copyWith(mobileDataReleases: v)),
    };
    return SwitchListTile(
      key: ValueKey('mobile-data-${kind.name}'),
      title: Text(title),
      subtitle: Text(hint),
      value: value,
      onChanged: s.mobileData ? null : (v) => _set(ref, (c) => write(c, v)),
    );
  }
}
