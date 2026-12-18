import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/section_header.dart';

/// Saves [q] as the newest Library search: no blanks, no case-insensitive doubles, at most 10 (D-1048).
void rememberLibrarySearch(WidgetRef ref, String q) {
  final t = q.trim();
  if (t.isEmpty) return;
  ref.read(settingsProvider.notifier).update(
    (s) => s.copyWith(
      recentLibrarySearches: [
        t,
        ...s.recentLibrarySearches.where((e) => e.toLowerCase() != t.toLowerCase()),
      ].take(10).toList(),
    ),
  );
}

/// The Library's own history, shown while the search field is empty.
class LibraryRecentSearches extends ConsumerWidget {
  const LibraryRecentSearches({super.key, required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recents = ref.watch(settingsProvider.select((s) => s.recentLibrarySearches.take(10).toList()));
    if (recents.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    return ListView(
      children: [
        SectionHeader(l.recentSearches),
        for (final q in recents)
          ListTile(
            leading: Icon(Icons.search_rounded, color: context.cc.textMuted),
            title: Text(q, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: IconButton(
              tooltip: l.removeRecentSearch(q),
              icon: const Icon(Icons.close_rounded),
              onPressed: () => ref.read(settingsProvider.notifier).update(
                (s) => s.copyWith(recentLibrarySearches: [...s.recentLibrarySearches]..remove(q)),
              ),
            ),
            onTap: () => onPick(q),
          ),
      ],
    );
  }
}
