import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/track_ops.dart';
import '../../../providers/duplicate_providers.dart';
import '../../../providers/selection_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/library_check_providers.dart' show LibraryCheckSection;
import '../library/library_check_screen.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/track_row.dart';
import '../../widgets/track_row_selection.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';

/// Settings → Hidden tracks: the duplicates a merge hid, with «Restore» (one
/// by one from the ⋮ menu, or several at once from the selection bar).
class HiddenTracksScreen extends ConsumerWidget {
  const HiddenTracksScreen({super.key});

  static final _key = SelectionKey.hidden.key;

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
    Set<int> ids,
  ) async {
    final l = context.l10n;
    await ref.read(trackOpsProvider).setIgnored(ids, false);
    ref.read(selectionProvider(_key).notifier).clear();
    if (!context.mounted) return;
    showMsg(context, l.hiddenRestored(ids.length));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final hidden = ref.watch(hiddenTracksProvider);
    final tracks = hidden.value ?? const [];
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final picked = ref.watch(selectionProvider(_key));
    final selection = RowSelection(
      listKey: _key,
      visibleIds: [for (final t in tracks) t.id],
    );
    final extent = trackRowExtentOf(context, compact);
    final notifier = ref.read(selectionProvider(_key).notifier);
    return SelectionScope(
      listKey: _key,
      visibleIds: selection.visibleIds,
      child: Scaffold(
        appBar: picked.active
            ? PreferredSize(
                preferredSize: const Size.fromHeight(kToolbarHeight),
                child: SelectionBarFrame(
                  count: picked.count,
                  onClose: notifier.clear,
                  onSelectAll: () => notifier.selectAll(selection.visibleIds),
                  actions: [
                    IconButton(
                      key: const ValueKey('restore-selected'),
                      tooltip: l.hiddenRestore,
                      icon: const Icon(Icons.visibility_outlined),
                      onPressed: () => _restore(context, ref, picked.ids),
                    ),
                  ],
                ),
              )
            : CcAppBar(compactTitle: true, title: l.hiddenTracksTitle),
        body: PageFrame.list(
          child: AsyncBody(
            value: hidden,
            onRetry: () => ref.invalidate(hiddenTracksProvider),
            isEmpty: (list) => list.isEmpty,
            empty: EmptyState(
                  icon: Icons.visibility_off_outlined,
                  message: l.hiddenTracksEmpty,
                  help: l.hiddenTracksHint,
                  actionLabel: l.duplicatesTitle,
                  onAction: () => LibraryCheckScreen.open(
                    context,
                    ref,
                    section: LibraryCheckSection.duplicates,
                  ),
                ),
            data: (_) => Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(CcDims.margin),
                      child: Text(
                        l.hiddenTracksHint,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: context.cc.textMuted),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: tracks.length,
                        itemExtent: extent,
                        itemBuilder: (_, i) => LiveTrackRow(
                          track: tracks[i],
                          compact: compact,
                          selection: selection,
                          onTap: () {},
                          onMore: () =>
                              _restore(context, ref, {tracks[i].id}),
                        ),
                      ),
                    ),
                  ],
                ),
          ),
        ),
      ),
    );
  }
}
