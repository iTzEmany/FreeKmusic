import 'package:flutter/gestures.dart' show kTouchSlop;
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

/// Calls [onTapped] when a tap (not a scroll) ends on a result.
class TappedResults extends StatefulWidget {
  const TappedResults({super.key, required this.onTapped, required this.child});

  final VoidCallback onTapped;
  final Widget child;

  @override
  State<TappedResults> createState() => _TappedResultsState();
}

class _TappedResultsState extends State<TappedResults> {
  Offset? _down;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (e) => _down = e.position,
    onPointerUp: (e) {
      final d = _down;
      _down = null;
      if (d != null && (e.position - d).distance < kTouchSlop) widget.onTapped();
    },
    child: widget.child,
  );
}

/// The Library's own history, shown while the search field is empty.
class LibraryRecentSearches extends ConsumerWidget {
  const LibraryRecentSearches({super.key, required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recents = ref.watch(settingsProvider.select((s) => s.recentLibrarySearches));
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
