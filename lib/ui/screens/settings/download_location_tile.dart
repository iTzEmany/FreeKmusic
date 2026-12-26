import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/platform.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/storage_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../core/storage_volumes.dart' show sdRootOf;
import 'settings_choice_sheet.dart';
import 'settings_value_tile.dart';
import '../../../services/files/media_publisher.dart' show publishesToMediaStore;

/// D-579: where downloads (and the stream cache) go. Android: internal or the SD
/// card, only with a card; desktop: the fixed folder (D-666).
class DownloadLocationTile extends ConsumerWidget {
  const DownloadLocationTile({super.key});

  /// Stores the new location; the stream cache moves at the next start (`main` then drops the old one).
  Future<void> _set(WidgetRef ref, String v) async =>
      ref.read(settingsProvider.notifier).update((s) => s.copyWith(downloadLocation: v));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final location = ref.watch(settingsProvider.select((s) => s.downloadLocation));
    void set(String v) => _set(ref, v);
    if (!isAndroid) {
      return ListTile(
        title: Text(l.downloadFolder),
        // D-666: fixed, no picker. A folder chosen before stays until the user goes back to the default.
        subtitle: Text(location.isEmpty ? l.downloadFolderDefault : location),
        trailing: location.isEmpty
            ? null
            : IconButton(icon: const Icon(Icons.restart_alt), tooltip: l.downloadFolderReset, onPressed: () => set('')),
      );
    }
    final sds = ref.watch(sdVolumesProvider).value ?? const [];
    if (sds.isEmpty && location.isEmpty) return const SizedBox.shrink();
    // The chosen card may be gone: say so instead of showing «internal».
    final missing = location.isNotEmpty && !sds.contains(location);
    final legacy = !(ref.watch(_mediaStoreProvider).value ?? true);
    String name(String v) => v.isEmpty
        ? l.downloadMemoryInternal
        : sds.contains(v)
            ? l.downloadMemorySd(p.basename(sdRootOf(v) ?? v))
            : l.downloadMemorySdMissing(p.basename(sdRootOf(v) ?? v));
    return SettingsValueTile(
      title: l.downloadMemory,
      value: name(location),
      hint: [if (location.isNotEmpty && legacy) l.downloadMemorySdLegacy, l.downloadMemoryRestart].join('\n'),
      onTap: () async {
        final v = await showSettingsChoice<String>(
          context,
          title: l.downloadMemory,
          current: location,
          options: [for (final d in ['', if (missing) location, ...sds]) (value: d, label: name(d), hint: null)],
        );
        if (v != null && v != location) set(v);
      },
    );
  }
}

final _mediaStoreProvider = FutureProvider.autoDispose<bool>((ref) => publishesToMediaStore());
