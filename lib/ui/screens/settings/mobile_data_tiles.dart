import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/settings/settings_store.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/releases_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/tokens.dart';

/// AV5 with «Usa i dati mobili» on (F-1628): the exceptions have nothing to say, only the way to turn it off.
class MobileDataNotNeeded extends ConsumerWidget {
  const MobileDataNotNeeded({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.all(CcDims.gap16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.mobileDataNotNeeded),
          const SizedBox(height: CcDims.gap12),
          FilledButton(
            key: const ValueKey('mobile-data-turn-off'),
            onPressed: () => _set(ref, (c) => c.copyWith(mobileData: false)),
            child: Text(l.mobileDataTurnOff),
          ),
        ],
      ),
    );
  }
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
      onChanged: (v) => _set(ref, (c) => write(c, v)),
    );
  }
}
