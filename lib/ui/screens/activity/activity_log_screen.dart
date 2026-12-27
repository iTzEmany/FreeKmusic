import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/shelf_scroller.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/settings_providers.dart';

import '../../../core/app_log.dart';
import '../../../core/clock.dart';
import '../../../core/text/song_key.dart' show mixDiffers;
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/activity_log_providers.dart';
import '../../../data/db/app_database.dart' show Track;
import '../../../providers/activity_providers.dart' show ActivityKind;
import '../../../data/repositories/import_repository.dart'
    show ImportStatus, PlaylistImportX;
import '../../../providers/import_providers.dart';
import '../../../providers/recognition_providers.dart';
import '../../../data/repositories/track_identity.dart'
    show Recognition, RecogSource;
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/cc_tile.dart';
import '../../widgets/confirm.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/show_msg.dart';
import '../library/second_opinion_log_screen.dart';
import '../now_playing/proposal_card.dart' show identLabel, recogSourceLabel;
import 'activity_log_entry.dart';
import 'enrich_round_screen.dart';
import 'proposals_screen.dart';
import '../../widgets/action_catalog.dart';

/// «Recognized: AcoustID 3, text 5» from the `sources` of a round's `detail`.
@visibleForTesting
String? recogSourcesLine(AppLocalizations l, Map<String, Object?>? detail) {
  final raw = detail?['sources'];
  if (raw is! Map) return null;
  final shown = [
    for (final s in RecogSource.values)
      if (raw[s.name] case final int n when n > 0)
        '${recogSourceLabel(l, s)} $n',
  ];
  return shown.isEmpty ? null : l.logRecogSources(shown.join(', '));
}

/// What ended in the background (downloads, transfers, imports, scans and
/// other jobs), newest first, by day, with filters. On a wide window the line
/// picked is shown in a side panel.
class ActivityLogScreen extends ConsumerStatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  ConsumerState<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends ConsumerState<ActivityLogScreen> {
  LogArea _area = LogArea.all;

  /// Days whose downloads are shown one by one (the day is a key that outlives a new download).
  final _open = <DateTime>{};
  int? _selectedId;

  /// Wide: the row picked if it is still shown, else the first one shown.
  LogRow? _selected(LogSections sections) {
    final shown = [...sections.attention, for (final d in sections.days) ...d.rows];
    return shown.firstWhereOrNull((r) => r.entry.id == _selectedId) ??
        shown.firstOrNull;
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(ref.read(activityLogProvider.notifier).prune);
  }

  /// Where a line leads on its own, if it does.
  VoidCallback? _opener(LogEntry e) => switch (e.item?.kind) {
    ActivityKind.secondOpinion => () => ShellNav.open<void>(
      context,
      const SecondOpinionLogScreen(),
    ),
    ActivityKind.enrichBackground => () => ShellNav.open<void>(
      context,
      EnrichRoundScreen(entry: e),
    ),
    _ => null,
  };

  /// [day] is null for a «Da guardare» row, which is never grouped.
  void _tap(LogRow row, DateTime? day, bool wide) {
    final e = row.entry;
    if (wide) setState(() => _selectedId = e.id);
    if (row.group.isNotEmpty && day != null) {
      setState(() => _open.contains(day) ? _open.remove(day) : _open.add(day));
    } else if (!wide) {
      final open = _opener(e);
      if (open != null) {
        open();
      } else {
        _showDetail(e);
      }
    }
  }

  void _showDetail(LogEntry e) => showCcSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SafeArea(
      child: LogDetail(e, sources: recogSourcesLine(context.l10n, e.detail)),
    ),
  );

  /// «Come risolvere»: always the guide, even on a row already picked on desktop.
  void _how(LogRow row, bool wide) {
    if (wide) setState(() => _selectedId = row.entry.id);
    _showDetail(row.entry);
  }

  Future<void> _clear() async {
    final l = context.l10n;
    final ok = await showConfirm(
      context,
      title: l.logClearTitle,
      body: l.logClearBody,
      confirmLabel: l.logClearConfirm,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await ref.read(activityLogProvider.notifier).clear();
  }

  Future<void> _cancelAll() async {
    final l = context.l10n;
    final ok = await showConfirm(
      context,
      title: l.logCancelAllTitle,
      body: l.logCancelAllBody,
      confirmLabel: l.logCancelAllConfirm,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await _guarded(ref.read(playlistImportServiceProvider).cancelAll);
  }

  Future<void> _guarded(Future<void> Function() act) async {
    final l = context.l10n;
    try {
      await act();
    } on Object catch (e, st) {
      AppLog.e('import bulk action failed', e, st);
      if (mounted) showMsg(context, l.logImportsActionFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    final log = ref.watch(activityLogProvider);
    final sections = groupLogSections(log.entries, _area, log.attention);
    // A filter may show nothing of the first page: read on until it does (not when it has no line at all).
    if (sections.days.isEmpty &&
        log.entries.isNotEmpty &&
        log.hasMore &&
        (log.counts[_area] ?? 0) > 0) {
      Future.microtask(ref.read(activityLogProvider.notifier).loadMore);
    }
    final sel = wide ? _selected(sections) : null;
    final list = _list(context, log, sections, wide, sel);
    return Scaffold(
      appBar: CcAppBar(
        title: l.activityLog,
        actions: [
          if (log.entries.isNotEmpty)
            IconButton(
              icon: Icon(CatalogAction.more.icon),
              tooltip: MaterialLocalizations.of(context).showMenuTooltip,
              onPressed: () => showCcActionSheet<void>(
                context: context,
                groups: [
                  [
                    CcAction(
                      icon: Icons.delete_sweep_outlined,
                      label: l.logClearMenu,
                      destructive: true,
                      onTap: _clear,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
      body: PageFrame(
          child: wide
              ? Row(
                  children: [
                    Expanded(child: list),
                    const VerticalDivider(width: 1),
                    SizedBox(
                      width: 400,
                      child: sel == null
                          ? EmptyState(
                              icon: Icons.receipt_long_rounded,
                              message: l.logPickEntry,
                            )
                          : LogDetail(
                              sel.entry,
                              group: sel.group,
                              sources: recogSourcesLine(l, sel.entry.detail),
                              onOpen: _opener(sel.entry),
                            ),
                    ),
                  ],
                )
              : list,
      ),
    );
  }

  Widget _list(
    BuildContext context,
    ActivityLogState log,
    LogSections sections,
    bool wide,
    LogRow? sel,
  ) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.fromMillisecondsSinceEpoch(nowMs());
    final proposals = ref.watch(proposalsProvider).value ?? const [];
    final showPending =
        proposals.isNotEmpty &&
        (_area == LogArea.all || _area == LogArea.songs);
    final unfinished = ref.watch(unfinishedImportsProvider).value ?? const [];
    final importing = unfinished.isNotEmpty;
    final running = unfinished.any((i) => i.state == ImportStatus.running);
    final days = sections.days;
    LogEntryCard card(LogRow row, DateTime? day) => LogEntryCard(
      row: row,
      expanded: _open.contains(day),
      selected: wide ? sel != null && identical(sel.entry, row.entry) : null,
      onTap: () => _tap(row, day, wide),
      onHow: () => _how(row, wide),
    );
    Widget section(String label, int count, List<LogRow> rows, DateTime? day, {bool last = false}) =>
        SliverMainAxisGroup(
          slivers: [
            PinnedHeaderSliver(child: _SectionHeader(label, count)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
              sliver: SliverList.separated(
                itemCount: rows.length,
                separatorBuilder: (_, _) => const SizedBox(height: CcDims.gap8),
                itemBuilder: (_, i) {
                  if (last && i == rows.length - 1 && log.hasMore) {
                    Future.microtask(ref.read(activityLogProvider.notifier).loadMore);
                  }
                  return card(rows[i], day);
                },
              ),
            ),
          ],
        );
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap4),
            child: Text(l.logLead, style: theme.bodyMedium?.copyWith(color: context.cc.textMuted)),
          ),
        ),
        if (importing)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
              child: Wrap(
                spacing: CcDims.gap8,
                children: [
                  if (running)
                    TextButton.icon(
                      key: const ValueKey('pause-all'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      icon: const Icon(Icons.pause_rounded),
                      label: Text(l.logPauseAll),
                      onPressed: () => _guarded(
                        ref.read(playlistImportServiceProvider).pauseAll,
                      ),
                    ),
                  TextButton.icon(
                    key: const ValueKey('cancel-all'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.close_rounded),
                    label: Text(l.logCancelAll),
                    onPressed: _cancelAll,
                  ),
                ],
              ),
            ),
          ),
        if (log.entries.isNotEmpty)
          SliverToBoxAdapter(
            child: _Filters(selected: _area, onSelected: (a) => setState(() => _area = a)),
          ),
        if (showPending) SliverToBoxAdapter(child: _Pending(proposals)),
        if (days.isEmpty && sections.attention.isEmpty)
          SliverToBoxAdapter(
            child: log.entries.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_rounded,
                    message: l.activityLogEmpty,
                  )
                : Padding(
                    padding: const EdgeInsets.all(CcDims.margin),
                    child: Text(l.logNoMatch, style: theme.bodyMedium),
                  ),
          ),
        if (sections.attention.isNotEmpty)
          section(l.logAttention, sections.attention.length, sections.attention, null),
        for (final (di, day) in days.indexed)
          section(
            logDayLabel(l, locale, day.day, now),
            day.rows.fold(0, (a, r) => a + (r.group.isEmpty ? 1 : r.group.length)),
            day.rows,
            day.day,
            last: di == days.length - 1,
          ),
        if (log.entries.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(CcDims.margin).withDock(context),
              child: Text(
                l.logRetention,
                style: theme.bodySmall?.copyWith(color: context.cc.textMuted),
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionHeader extends ConsumerWidget {
  const _SectionHeader(this.label, this.count);

  final String label;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context).textTheme;
    // With a page backdrop the header is see-through (blurring what scrolls under it), not a solid box.
    // The blur follows the setting `blurredChrome` like BlurredChrome (off: solid).
    final backdrop = Theme.of(context).scaffoldBackgroundColor.a == 0 &&
        ref.watch(settingsProvider.select((s) => s.blurredChrome));
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap12, CcDims.margin, CcDims.gap6),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(label, style: theme.titleSmall),
            ),
          ),
          Text(
            context.l10n.logDayCount(count),
            style: theme.bodySmall?.copyWith(color: context.cc.textMuted),
          ),
        ],
      ),
    );
    if (!backdrop) return ColoredBox(color: context.cc.bg, child: body);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: body,
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.selected, required this.onSelected});

  final LogArea selected;
  final ValueChanged<LogArea> onSelected;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String name(LogArea a) => switch (a) {
      LogArea.all => l.logAreaAll,
      LogArea.songs => l.logAreaSongs,
      LogArea.online => l.logAreaOnline,
      LogArea.system => l.logAreaSystem,
    };
    return ShelfScroller(
      builder: (_, controller) => SingleChildScrollView(
      controller: controller,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: CcDims.margin,
        vertical: CcDims.gap8,
      ),
      child: Row(
        children: [
          for (final a in LogArea.values)
            Padding(
              padding: const EdgeInsets.only(right: CcDims.gap8),
              child: ChoiceChip(label: Text(name(a)), selected: selected == a, onSelected: (_) => onSelected(a)),
            ),
        ],
      ),
      ),
    );
  }
}

/// «Da confermare (N)»: two of the proposals and the way to the rest.
class _Pending extends StatelessWidget {
  const _Pending(this.proposals);

  final List<({Track track, Recognition rec})> proposals;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final title = l.recogToConfirm(proposals.length);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: CcDims.margin,
        vertical: CcDims.gap4,
      ),
      child: CcTile(
        key: const ValueKey('to-confirm'),
        semanticsLabel: '$title. ${l.logPendingSub}',
        onTap: () => ShellNav.open<void>(context, const ProposalsScreen()),
        child: Padding(
          padding: const EdgeInsets.all(CcDims.gap12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.rule_rounded, color: cc.accentSoft),
                  const SizedBox(width: CcDims.gap12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.titleSmall),
                        Text(
                          l.logPendingSub,
                          style: theme.bodyMedium?.copyWith(
                            color: cc.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: CcDims.gap12),
                  Text(
                    l.logPendingReview,
                    style: theme.labelLarge?.copyWith(color: cc.accentSoft),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              for (final p in proposals.take(2))
                Padding(
                  padding: const EdgeInsets.only(top: CcDims.gap8, left: 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        identLabel(l, p.track.title, p.track.artist),
                        style: theme.bodyMedium?.copyWith(
                          color: cc.textMuted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      Text(
                        // «da → a» in words, not only the strike-through.
                        '→ ${identLabel(
                          l,
                          p.rec.identity!.title,
                          p.rec.identity!.artist,
                        )}',
                        style: theme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (mixDiffers(p.track.title, p.rec.identity!.title))
                        Text(
                          l.logMixDiffers,
                          style: theme.bodySmall?.copyWith(color: cc.accentSoft),
                        ),
                    ],
                  ),
                ),
              if (proposals.length > 2)
                Padding(
                  padding: const EdgeInsets.only(top: CcDims.gap8, left: 36),
                  child: Text(
                    l.logPendingMore(proposals.length - 2),
                    style: theme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
