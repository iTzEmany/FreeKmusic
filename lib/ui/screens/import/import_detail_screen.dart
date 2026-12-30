import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/import_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/import_providers.dart';
import '../../../services/import/import_row_phase.dart';
import '../../../services/import/playlist_import_service.dart' show ImportWait;
import '../../../services/online/ytdlp/download_queue.dart';
import '../../shell/shell_nav.dart';
import '../../theme/app_theme.dart' show rowExtentOf;
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
import '../../widgets/empty_state.dart';
import '../../../core/text/format_utils.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/keep_offline_action.dart';
import '../../../providers/import_labels.dart';
import 'import_plan_screen.dart';
import 'import_review_screen.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';

enum _Filter { all, active, problems, done }

/// One import, all its songs in one list (also when it was made «a blocchi»),
/// each with the phase it is in: waiting, searching, downloading, tags and
/// cover, done, or what went wrong.
class ImportDetailScreen extends ConsumerStatefulWidget {
  const ImportDetailScreen({super.key, required this.importId});

  /// Any block of the import.
  final int importId;

  @override
  ConsumerState<ImportDetailScreen> createState() => _ImportDetailScreenState();
}

class _ImportDetailScreenState extends ConsumerState<ImportDetailScreen> {
  _Filter _filter = _Filter.all;
  late final List<OpenImportPage> _openPages = ref.read(openImportPagesProvider);
  late final OpenImportPage _page = (importId: widget.importId, visible: _visible);

  /// On screen: its tab shown and no route above it, in any navigator.
  bool _visible() {
    if (!mounted || !TickerMode.valuesOf(context).enabled) return false;
    BuildContext? below = context;
    while (below != null) {
      final route = ModalRoute.of(below);
      if (route == null) return true;
      if (!route.isCurrent) return false;
      below = route.navigator?.context;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    _openPages.add(_page);
  }

  @override
  void dispose() {
    _openPages.remove(_page);
    super.dispose();
  }

  bool _shows(RowPhase p) => switch (_filter) {
    _Filter.all => true,
    _Filter.active => p.active,
    _Filter.problems => p.problem,
    _Filter.done => p.settled,
  };

  Future<void> _cancel(int id) async {
    final l = context.l10n;
    final ok = await showConfirm(
      context,
      title: l.csvImportCancelTitle,
      body: l.csvImportCancelBody,
      confirmLabel: l.csvImportCancelGo,
      destructive: true,
    );
    if (ok) await ref.read(playlistImportServiceProvider).cancelChain(id);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = ref.watch(importChainProgressProvider(widget.importId));
    final rows = ref.watch(importRowsProvider(widget.importId)).rows;
    final wait = ref.watch(importWaitProvider).value;
    int count(bool Function(RowPhase) test) => rows.where((r) => test(r.$2)).length;
    final shown = [
      for (final r in rows)
        if (_shows(r.$2)) r,
    ];
    final active = count((p) => p.active);
    final problems = count((p) => p.problem);
    final done = count((p) => p.settled);
    // A skipped song is over, but it is not there to play.
    final ready = count((p) => p == RowPhase.downloaded || p == RowPhase.linked);
    // A cancelled import waits for no choice.
    final toChoose = p != null && p.open ? count((p) => p == RowPhase.planned) : 0;
    final svc = ref.read(playlistImportServiceProvider);
    final unfinished = p != null && p.done < p.total;
    final finished = p != null && !unfinished && toChoose == 0;
    return Scaffold(
      appBar: CcAppBar(
        contentWidth: CcDims.listWidth,
        titleWidget: Text(
          p?.name ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (finished)
            IconButton(
              tooltip: CatalogAction.download.label(l),
              icon: const Icon(Icons.download_rounded),
              onPressed: () => keepOfflineIdsFlow(context, ref, [for (final r in rows) ?r.$1.trackId]),
            ),
          if (unfinished && !p.stalled)
            IconButton(
              tooltip: p.paused ? l.csvImportResume : l.csvImportPause,
              icon: Icon(
                p.paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              ),
              onPressed: () =>
                  p.paused ? svc.resumeChain(p.id) : svc.pauseChain(p.id),
            ),
          if (p != null && (unfinished || toChoose > 0))
            IconButton(
              tooltip: l.cancel,
              icon: const Icon(Icons.close_rounded),
              onPressed: () => _cancel(p.id),
            ),
        ],
      ),
      body: PageFrame.list(
        child: CustomScrollView(
          slivers: [
            SliverList.list(
              children: [
                if (p != null)
                  _ChainStatus(
                    p: p,
                    wait: wait,
                    ready: ready,
                    total: rows.length,
                    active: active,
                    problems: problems,
                    toChoose: toChoose,
                    onChoose: () => ShellNav.open<void>(
                      context,
                      ImportPlanScreen(
                        importId: rows.firstWhere((r) => r.$2 == RowPhase.planned).$1.importId,
                        reviewPage: (id) => ImportReviewScreen(importId: id),
                      ),
                    ),
                    // The remedy opens on the block of the first song that needs it.
                    onFix: () => ShellNav.open<void>(
                      context,
                      ImportReviewScreen(importId: rows.firstWhere((r) => r.$2.problem).$1.importId),
                    ),
                  ),
                _Filters(
                  selected: _filter,
                  onChanged: (f) => setState(() => _filter = f),
                  total: rows.length,
                  active: active,
                  problems: problems,
                  done: done,
                ),
              ],
            ),
            if (shown.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(icon: Icons.list_rounded, message: l.importRowsNone),
              )
            else
              SliverFixedExtentList.builder(
                itemExtent: rowExtentOf(context, 64),
                itemCount: shown.length,
                itemBuilder: (_, i) => _SongRow(
                  key: ValueKey((shown[i].$1.importId, shown[i].$1.rowIndex)),
                  item: shown[i].$1,
                  phase: shown[i].$2,
                ),
              ),
            SliverPadding(padding: EdgeInsets.only(bottom: context.dockInset)),
          ],
        ),
      ),
    );
  }
}

/// Watches its own download only, so progress rebuilds this row alone (F-1889).
class _SongRow extends ConsumerWidget {
  const _SongRow({super.key, required this.item, required this.phase});

  final PlaylistImportItem item;
  final RowPhase phase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final download = ref.watch(importDownloadsProvider.select((m) => m[(item.importId, item.rowIndex)]));
    final color = phase.problem
        ? cc.error
        : phase.active
        ? cc.accentSoft
        : cc.textMuted;
    return InkWell(
      // A song that needs the user opens the review of its block.
      onTap: phase.problem
          ? () => ShellNav.open<void>(
              context,
              ImportReviewScreen(importId: item.importId),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
        child: Row(
          children: [
            SizedBox(width: 28, child: Center(child: _RowLeading(phase: phase, download: download, color: color))),
            const SizedBox(width: CcDims.gap12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodyLarge,
                  ),
                  Text(
                    '${item.artistList.join(', ')}, ${rowPhaseLabel(l, phase, download)}',
                    // Large text: the state wraps under the artist, it is what the row is for.
                    maxLines: MediaQuery.textScalerOf(context).scale(10) >= 15 ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodyMedium?.copyWith(
                      color: phase.active || phase.problem ? color : null,
                    ),
                  ),
                ],
              ),
            ),
            if (phase.problem) Icon(Icons.chevron_right_rounded, color: cc.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Where the import stands, in one sentence, with the one thing to do.
class _ChainStatus extends StatelessWidget {
  const _ChainStatus({
    required this.p,
    required this.wait,
    required this.ready,
    required this.total,
    required this.active,
    required this.problems,
    required this.toChoose,
    required this.onChoose,
    required this.onFix,
  });

  final ImportProgress p;
  final ImportWait? wait;
  final int ready, total, active, problems, toChoose;
  final VoidCallback onChoose, onFix;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final sentence = [
      if (p.paused && !p.stalled) l.importStatusPaused,
      l.importStatusReady(ready, total),
      if (active > 0) l.importStatusActive(active),
      if (toChoose > 0) l.importStatusToChoose(toChoose),
      if (problems > 0) l.importStatusToFix(problems),
    ].join(', ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Announced at rest only: between two songs nothing is active either.
          Semantics(
            container: true,
            liveRegion: p.paused || (p.done >= p.total && active == 0),
            child: Text(sentence, style: theme.titleMedium),
          ),
          if (p.eta != null)
            Text(etaLabel(l, p.eta!), style: theme.bodyMedium?.copyWith(color: cc.textMuted)),
          const SizedBox(height: CcDims.gap8),
          LinearProgressIndicator(value: p.fraction, semanticsLabel: l.importCheckedBar),
          if (wait != null && !p.paused)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap4),
              child: Semantics(
                liveRegion: true,
                child: Text(importWaitLabel(l, wait!), style: theme.bodyMedium?.copyWith(color: cc.accentSoft)),
              ),
            ),
          if (toChoose > 0) ...[
            const SizedBox(height: CcDims.gap8),
            FilledButton(onPressed: onChoose, child: Text(l.csvImportReview)),
          ],
          if (problems > 0) ...[
            const SizedBox(height: CcDims.gap8),
            FilledButton(onPressed: onFix, child: Text(l.importFixSongs(problems))),
          ],
        ],
      ),
    );
  }
}

/// Text only, on as few lines as it takes (D-1141, F-1939).
class _Filters extends StatelessWidget {
  const _Filters({
    required this.selected,
    required this.onChanged,
    required this.total,
    required this.active,
    required this.problems,
    required this.done,
  });

  final _Filter selected;
  final ValueChanged<_Filter> onChanged;
  final int total, active, problems, done;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final style = Theme.of(context).textTheme.labelLarge;
    Widget tab(_Filter f, String label) {
      final on = f == selected;
      return MergeSemantics(
        child: Semantics(
          button: true,
          selected: on,
          child: InkWell(
            onTap: () => onChanged(f),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              padding: const EdgeInsets.symmetric(horizontal: CcDims.gap6),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: on ? cc.accent : Colors.transparent, width: 3)),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: style?.copyWith(color: on ? cc.text : cc.textMuted, fontWeight: on ? FontWeight.w800 : null),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
      child: Wrap(
        spacing: CcDims.gap4,
        children: [
          tab(_Filter.all, '${l.importFilterAll} $total'),
          tab(_Filter.active, '${l.importFilterActive} $active'),
          tab(_Filter.problems, '${l.importFilterProblems} $problems'),
          tab(_Filter.done, '${l.importFilterDone} $done'),
        ],
      ),
    );
  }
}

class _RowLeading extends StatelessWidget {
  const _RowLeading({
    required this.phase,
    required this.download,
    required this.color,
  });

  final RowPhase phase;
  final DownloadItem? download;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return phase.active
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              // Before the first bytes the size is unknown: no empty ring.
              value:
                  phase == RowPhase.downloading && (download?.progress ?? 0) > 0
                  ? download!.progress
                  : null,
            ),
          )
        : Icon(
            switch (phase) {
              RowPhase.downloaded ||
              RowPhase.linked => Icons.check_circle_rounded,
              RowPhase.review => Icons.help_outline_rounded,
              RowPhase.notFound ||
              RowPhase.failed => Icons.error_outline_rounded,
              RowPhase.skipped ||
              RowPhase.removed => Icons.remove_circle_outline_rounded,
              _ => Icons.schedule_rounded,
            },
            color: color,
            size: 22,
          );
  }
}
