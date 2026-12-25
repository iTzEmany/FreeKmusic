import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_providers.dart';
import '../../../providers/share_hub.dart';
import '../../../services/jam/jam_models.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/panel_shell.dart';
import '../../widgets/segmented_blocks.dart';
import 'jam_parts.dart';
import 'jam_remote_sheets.dart';
import 'jam_command.dart' show sendJamCommand;
import 'jam_track_info_screen.dart';
import '../../widgets/action_catalog.dart';

/// The «Coda» tab of the panels: the shared queue on the player's own page frame.
class JamQueueSheet extends ConsumerWidget {
  const JamQueueSheet({super.key, required this.scrollController});

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final count = ref.watch(jamProvider.select((s) => s.jam?.items.length ?? 0));
    final isHost = ref.watch(jamProvider.select((s) => s.isHost));
    final together = ref.watch(jamProvider.select((s) => s.jam?.mode == JamMode.together));
    return PanelPage(
      title: l.jamQueue,
      subtitle: [if (count > 0) l.tracksCount(count), together ? l.jamModeTogether : l.jamModeHost].join(' · '),
      // Only the host can invite (D-1188); the header's button is under this sheet.
      actions: [
        if (isHost)
          TextButton.icon(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => JamInviteSheet.show(context),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
            label: Text(l.jamInviteShort),
          ),
      ],
      body: CustomScrollView(
        controller: scrollController,
        slivers: const [JamQueueSliver()],
      ),
    );
  }
}

/// Set around the drag proxy: the section heading above a row stays behind.
class _InProxy extends InheritedWidget {
  const _InProxy({required super.child});

  @override
  bool updateShouldNotify(_InProxy old) => false;
}

/// Mode, turn order and rows with ⋮ («Salta qui», «Rimuovi») and ≡ (drag to move): the
/// panel's body.
class JamQueueSliver extends ConsumerStatefulWidget {
  const JamQueueSliver({super.key});

  @override
  ConsumerState<JamQueueSliver> createState() => _JamQueueSliverState();
}

class _JamQueueSliverState extends ConsumerState<JamQueueSliver> {
  final _currentHeading = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrent());
  }

  /// The queue opens on the current track, the played ones above it. The list is
  /// lazy: page down until that row is built.
  void _showCurrent() {
    if (!mounted || (ref.read(jamProvider).jam?.currentIndex ?? 0) <= 0) return;
    final row = _currentHeading.currentContext;
    if (row != null) {
      Scrollable.ensureVisible(row);
      return;
    }
    final pos = Scrollable.maybeOf(context)?.position;
    // A finger on the list wins.
    if (pos == null || pos.isScrollingNotifier.value || pos.pixels >= pos.maxScrollExtent) return;
    pos.jumpTo(math.min(pos.pixels + pos.viewportDimension, pos.maxScrollExtent));
    WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrent());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = ref.watch(jamProvider);
    final jam = s.jam;
    final ctrl = ref.read(jamProvider.notifier);
    final ownId = ref.read(shareHubProvider.notifier).deviceId ?? '';
    final together = jam?.mode == JamMode.together;
    final items = jam?.items ?? const <JamItem>[];
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              CcDims.margin,
              CcDims.gap4,
              CcDims.margin,
              CcDims.gap8,
            ),
            child: _modeRow(context, l, s, ctrl),
          ),
        ),
        if (together && items.isNotEmpty) SliverToBoxAdapter(child: _turns(context, l, jam!)),
        if (items.isEmpty)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 240,
              child: EmptyState(
                icon: CatalogAction.queuePanel.icon,
                message: l.jamEmpty,
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.only(bottom: CcDims.margin),
            sliver: SliverReorderableList(
              proxyDecorator: (child, _, anim) =>
                  ccDragProxy(context, _InProxy(child: child), anim),
              itemCount: items.length,
              onReorderItem: (from, to) => together
                  ? null
                  : sendJamCommand(context, ctrl, JamCommand.move(items[from].id, to)),
              itemBuilder: (_, i) {
                final it = items[i];
                final isCurrent = i == jam!.currentIndex;
                final section = isCurrent
                    ? l.queueNowPlaying
                    : i == jam.currentIndex + 1
                    ? l.queueNext
                    : i == 0 && jam.currentIndex > 0
                    ? l.historyTitle
                    : null;
                final row = JamQueueRow(
                  item: it,
                  who: jamPersonName(l, ref, it.ownerDeviceId),
                  isCurrent: isCurrent,
                  index: i,
                  showHandle: !together,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => JamTrackInfoScreen(itemId: it.id),
                    ),
                  ),
                  onJump: () => sendJamCommand(context, ctrl, JamCommand.jump(it.id)),
                  // Host: any item; guest: only their own, not the playing one.
                  onRemove: s.isHost || (it.ownerDeviceId == ownId && !isCurrent)
                      ? () => sendJamCommand(context, ctrl, JamCommand.remove(it.id))
                      : null,
                );
                // Always a Column, so the item keeps its type when the heading moves.
                return Column(
                  key: ValueKey(it.id),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (section != null)
                      isCurrent ? KeyedSubtree(key: _currentHeading, child: _heading(section)) : _heading(section),
                    row,
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _heading(String title) => Builder(
    builder: (c) => Visibility(
      visible: c.getInheritedWidgetOfExactType<_InProxy>() == null,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap16, CcDims.margin, CcDims.gap8),
        child: PanelSection(title: title),
      ),
    ),
  );

  /// «Coda insieme»: who takes turns, and whose track comes next.
  Widget _turns(BuildContext context, AppLocalizations l, JamState jam) {
    final names = [for (final p in jam.participants) p.name.isEmpty ? l.jamGuest : p.name];
    final next = jam.items.elementAtOrNull(jam.currentIndex + 1);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
      child: Text(
        [
          if (names.isNotEmpty) l.jamTurnsOrder(names.join(' → ')),
          if (next != null) l.jamTurnsNext(jamPersonName(l, ref, next.ownerDeviceId)),
        ].join('\n'),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }

  /// Host: active choice; guest: read only, announced as such.
  Widget _modeRow(BuildContext context, AppLocalizations l, JamUiState s, JamController ctrl) {
    final mode = s.jam?.mode ?? JamMode.host;
    final row = SegmentedBlocks<JamMode>(
      items: [
        BlockItem(value: JamMode.host, label: l.jamModeHost),
        BlockItem(value: JamMode.together, label: l.jamModeTogether),
      ],
      selected: mode,
      onChanged: (m) => sendJamCommand(context, ctrl, JamCommand.setMode(m)),
    );
    if (s.isHost) return row;
    final name = mode == JamMode.host ? l.jamModeHost : l.jamModeTogether;
    return Semantics(
      label: '$name. ${l.jamModeGuestHint}',
      excludeSemantics: true,
      child: IgnorePointer(child: Opacity(opacity: 0.6, child: row)),
    );
  }
}
