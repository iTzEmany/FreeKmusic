import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/import_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/import_providers.dart';
import '../../../services/import/import_candidate.dart';
import '../../../services/import/import_row_phase.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/async_body.dart';
import '../../widgets/show_msg.dart';
import 'import_match.dart';
import 'import_plan_tile.dart';

/// «Rivedi prima di scaricare»: for each CSV row the video that would be
/// downloaded, with the other candidates to switch to, and one button to go.
class ImportPlanScreen extends ConsumerStatefulWidget {
  const ImportPlanScreen({super.key, required this.importId, required this.reviewPage});

  final int importId;

  /// The page for the songs still to fix; the caller builds it, so this file stays out of its import cycle.
  final Widget Function(int importId) reviewPage;

  @override
  ConsumerState<ImportPlanScreen> createState() => _ImportPlanScreenState();
}

class _ImportPlanScreenState extends ConsumerState<ImportPlanScreen> {
  int get importId => widget.importId;

  /// Rows the user unticked; every planned row starts ticked.
  final _off = <int>{};

  /// Rows showing their other results.
  final _open = <int>{};

  /// Doubtful at first sight: these stay on top, so a new choice does not move a row.
  final _doubtFirst = <int, bool>{};

  bool _busy = false;

  Future<void> _go(List<PlaylistImportItem> planned) async {
    if (_busy) return;
    setState(() => _busy = true);
    final nav = Navigator.of(context);
    final route = ModalRoute.of(context);
    final svc = ref.read(playlistImportServiceProvider);
    try {
      for (final i in planned) {
        if (_off.contains(i.rowIndex)) await svc.skip(importId, i.rowIndex);
      }
      await svc.startPlanned(importId);
    } on Object catch (e, st) {
      AppLog.w('import plan start failed', e, st);
      if (!mounted) return;
      setState(() => _busy = false);
      showMsg(context, context.l10n.csvImportStartFailed);
      return;
    }
    // Only this page is closed: not the one below, if the user already left.
    if (mounted && (route?.isCurrent ?? false)) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final found = ref.watch(importItemsProvider(importId));
    final items = found.value ?? const [];
    final planned = [
      for (final i in items)
        if (i.state == ImportItemStatus.planned) i,
    ];
    bool doubtful(PlaylistImportItem it) {
      final c = plannedCandidate(it, decodeCandidates(it.candidates));
      return c != null && matchDiff(l, it, c).off;
    }

    for (final i in planned) {
      _doubtFirst.putIfAbsent(i.rowIndex, () => doubtful(i));
    }
    // On screen only: the playlist keeps the order of the file (D-1470).
    final shown = [
      for (final first in [true, false])
        for (final i in planned)
          if (_doubtFirst[i.rowIndex] == first) i,
    ];
    final picked = planned.where((i) => !_off.contains(i.rowIndex)).length;
    final toCheck = planned.where(doubtful).length;
    // The whole import, not only this block: what «Scarica» leaves behind.
    final toFix = [
      for (final i in ref.watch(importChainItemsProvider(importId)) ?? const <PlaylistImportItem>[])
        if (rowPhase(i).problem) i,
    ];
    final fix = toFix.isEmpty ? null : l.importFixSongs(toFix.length);
    void openFix() => ShellNav.open<void>(context, widget.reviewPage(toFix.first.importId));

    return Scaffold(
      appBar: CcAppBar(contentWidth: CcDims.listWidth, title: l.csvImportPlanTitle),
      body: AsyncBody(
        value: found,
        onRetry: () => ref.invalidate(importItemsProvider(importId)),
        data: (_) => planned.isEmpty
          ? EmptyState(
              icon: Icons.check_circle_outline_rounded,
              message: l.csvImportPlanEmpty,
              actionLabel: fix,
              onAction: fix == null ? null : openFix,
            )
          : PageFrame.list(
            child: ListView.builder(
              itemCount: shown.length + 1,
              padding: const EdgeInsets.only(bottom: CcDims.gap8),
              itemBuilder: (_, n) {
                if (n == 0) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            [l.importPlanStatus(picked), if (toCheck > 0) l.importPlanToCheck(toCheck)].join(', '),
                            style: theme.titleMedium,
                          ),
                        ),
                        picked == planned.length
                            ? TextButton(
                                key: const ValueKey('plan-deselect-all'),
                                onPressed: () => setState(() => _off.addAll([for (final i in planned) i.rowIndex])),
                                child: Text(l.deselectAll),
                              )
                            : TextButton(
                                key: const ValueKey('plan-select-all'),
                                onPressed: () => setState(_off.clear),
                                child: Text(l.selectAll),
                              ),
                        if (fix != null) OutlinedButton(onPressed: openFix, child: Text(fix)),
                      ],
                    ),
                  );
                }
                final it = shown[n - 1];
                return ImportPlanTile(
                  key: ValueKey('plan-tile-${it.rowIndex}'),
                  importId,
                  it,
                  selected: !_off.contains(it.rowIndex),
                  open: _open.contains(it.rowIndex),
                  onSelected: (v) => setState(() => v ? _off.remove(it.rowIndex) : _off.add(it.rowIndex)),
                  onOpen: () => setState(
                    () => _open.contains(it.rowIndex) ? _open.remove(it.rowIndex) : _open.add(it.rowIndex),
                  ),
                );
              },
            ),
          ),
      ),
      bottomNavigationBar: planned.isEmpty
          ? null
          : SafeArea(
              // As wide as the list above it (desktop).
              child: PageFrame.list(
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.all(CcDims.margin),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: picked == 0 || _busy ? null : () => _go(planned),
                      icon: const Icon(Icons.download_rounded),
                      label: Text(l.csvImportPlanGo(picked)),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
