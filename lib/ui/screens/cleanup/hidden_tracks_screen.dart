import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/track_kinds.dart' show kStreamKind;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/track_ops.dart';
import '../../../providers/duplicate_providers.dart';
import '../../../providers/selection_providers.dart';
import '../../../providers/library_check_providers.dart' show LibraryCheckSection;
import '../library/library_check_screen.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/track_row_selection.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';

/// Settings → Hidden tracks: what a merge or the library check hid, with «Restore» (on the
/// row, or several at once from the selection bar) and «Undo».
class HiddenTracksScreen extends ConsumerStatefulWidget {
  const HiddenTracksScreen({super.key});

  @override
  ConsumerState<HiddenTracksScreen> createState() => _HiddenTracksScreenState();
}

class _HiddenTracksScreenState extends ConsumerState<HiddenTracksScreen> {
  static final _key = SelectionKey.hidden.key;

  /// Ids being restored: a double tap starts the work once.
  final _busy = <int>{};

  Future<void> _restore(List<Track> tracks) async {
    final ids = {for (final t in tracks) t.id}..removeAll(_busy);
    if (ids.isEmpty) return;
    _busy.addAll(ids);
    final l = context.l10n;
    // Held now: the snackbar and its «Undo» outlive this page.
    final ops = ref.read(trackOpsProvider);
    final messenger = ScaffoldMessenger.of(context);
    final selection = ref.read(selectionProvider(_key).notifier);
    try {
      await ops.setIgnored(ids, false);
      if (mounted) selection.clear();
      showSnackOn(
        messenger,
        tracks.length == 1 ? l.hiddenBack(tracks.single.title) : l.hiddenRestored(ids.length),
        action: SnackBarAction(
          label: l.undo,
          onPressed: () async {
            try {
              await ops.setIgnored(ids, true);
            } on Object catch (e, st) {
              AppLog.e('hide again failed', e, st);
              showMsgOn(messenger, l.loadFailed);
            }
          },
        ),
      );
    } on Object catch (e, st) {
      AppLog.e('restore hidden tracks failed', e, st);
      showMsgOn(messenger, l.loadFailed);
    } finally {
      _busy.removeAll(ids);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final hidden = ref.watch(hiddenTracksProvider);
    final tracks = hidden.value ?? const <Track>[];
    final picked = ref.watch(selectionProvider(_key));
    final visibleIds = [for (final t in tracks) t.id];
    final details = _tellApart(tracks);
    final notifier = ref.read(selectionProvider(_key).notifier);
    return SelectionScope(
      listKey: _key,
      visibleIds: visibleIds,
      child: Scaffold(
        appBar: picked.active
            ? PreferredSize(
                preferredSize: const Size.fromHeight(kToolbarHeight),
                child: SelectionBarFrame(
                  count: picked.count,
                  onClose: notifier.clear,
                  onSelectAll: () => notifier.selectAll(visibleIds),
                  actions: [
                    IconButton(
                      key: const ValueKey('restore-selected'),
                      tooltip: l.hiddenRestore,
                      icon: const Icon(Icons.visibility_outlined),
                      onPressed: () => _restore([
                        for (final t in tracks)
                          if (picked.contains(t.id)) t,
                      ]),
                    ),
                  ],
                ),
              )
            : CcAppBar(contentWidth: CcDims.listWidth, compactTitle: true, title: l.hiddenTracksTitle),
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(CcDims.margin),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l.hiddenStatus(tracks.length),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: tracks.length,
                    itemBuilder: (_, i) {
                      final t = tracks[i];
                      return _HiddenRow(
                        key: ValueKey(t.id),
                        track: t,
                        details: details[t.id] ?? const [],
                        selecting: picked.active,
                        selected: picked.contains(t.id),
                        onToggle: () => notifier.toggle(t.id),
                        onRange: () => notifier.selectRange(visibleIds, t.id),
                        onRestore: () => _restore([t]),
                      );
                    },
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

/// For each row that shares title and artist with another: file name, folder when the names are equal too,
/// and the bitrate if known. A stream has no file.
Map<int, List<String>> _tellApart(List<Track> tracks) {
  final alike = <(String, String), List<Track>>{};
  for (final t in tracks) {
    (alike[(t.title.toLowerCase(), (t.artist ?? '').toLowerCase())] ??= []).add(t);
  }
  return {
    for (final group in alike.values)
      if (group.length > 1)
        for (final t in group)
          t.id: [
            if (t.kind != kStreamKind) ...[
              p.basename(t.path),
              if (group.any((o) => o.id != t.id && p.basename(o.path) == p.basename(t.path))) p.dirname(t.path),
            ],
            if (t.bitrateKbps != null) '${t.bitrateKbps} kbps',
          ],
  };
}

/// Cover, title and artist, then «Restore» (under them at large text). Not a button by itself:
/// a long press (Ctrl or Shift + click on a desktop) picks it.
class _HiddenRow extends StatelessWidget {
  const _HiddenRow({
    super.key,
    required this.track,
    required this.details,
    required this.selecting,
    required this.selected,
    required this.onToggle,
    required this.onRange,
    required this.onRestore,
  });

  final Track track;

  /// What tells this row from one that reads the same.
  final List<String> details;
  final bool selecting, selected;
  final VoidCallback onToggle, onRange, onRestore;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final desktop = switch (Theme.of(context).platform) {
      TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => false,
      _ => true,
    };
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(track.title, style: theme.bodyLarge),
        if ((track.artist ?? '').isNotEmpty) Text(track.artist!, style: theme.bodyMedium),
        for (final d in details) Text(d, style: theme.bodyMedium?.copyWith(color: cc.textMuted)),
      ],
    );
    final button = selecting
        ? null
        : OutlinedButton(
            onPressed: onRestore,
            child: Text(l.hiddenRestore, semanticsLabel: l.hiddenRestoreName([track.title, ...details].join(', '))),
          );
    // On a desktop the row does nothing on its own (only Ctrl/Shift + click): no stop for keyboard or reader.
    final inert = desktop && !selecting;
    return Semantics(
      container: true,
      selected: selecting ? selected : null,
      onLongPress: inert ? onToggle : null,
      child: InkWell(
        canRequestFocus: !inert,
        excludeFromSemantics: inert,
        onTap: selecting || desktop
            ? () {
                final keys = HardwareKeyboard.instance;
                if (keys.isShiftPressed) {
                  onRange();
                } else if (selecting || keys.isControlPressed || keys.isMetaPressed) {
                  onToggle();
                }
              }
            : null,
        onLongPress: onToggle,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          color: selected ? cc.accentSoft.withValues(alpha: 0.14) : null,
          padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
          child: Row(
            children: [
              selecting
                  ? SelectionBox(selected: selected, size: CcDims.rowCover)
                  : CoverImage(coverKey: track.coverKey, size: CcDims.rowCover),
              const SizedBox(width: CcDims.gap12),
              Expanded(
                child: button == null
                    ? texts
                    : LayoutBuilder(
                        builder: (context, c) {
                          // Under the texts when beside them the title would get too little.
                          final label = TextPainter(
                            text: TextSpan(text: l.hiddenRestore, style: theme.labelLarge),
                            textDirection: Directionality.of(context),
                            textScaler: MediaQuery.textScalerOf(context),
                          )..layout();
                          final width = label.width + CcDims.gap48; // the button's side padding
                          label.dispose();
                          final beside = c.maxWidth - width - CcDims.gap12;
                          if (beside >= MediaQuery.textScalerOf(context).scale(_minTitleWidth)) {
                            return Row(
                              children: [
                                Expanded(child: texts),
                                const SizedBox(width: CcDims.gap12),
                                button,
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [texts, const SizedBox(height: CcDims.gap8), button],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The least a song's title gets (at text scale 1) before «Restore» moves under it.
const _minTitleWidth = 120.0;
