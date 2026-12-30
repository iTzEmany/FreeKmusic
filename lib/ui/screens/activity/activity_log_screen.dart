import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/clock.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/enrich_parts.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/activity_log_providers.dart';
import '../../../providers/activity_providers.dart' show ActivityKind;
import '../../../providers/enrich_completer_providers.dart';
import '../../../providers/import_providers.dart';
import '../../../services/import/import_chain.dart';
import '../../../providers/nav_providers.dart' show searchHasMusicProvider;
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/podcast_providers.dart' show podcastDownloadsProvider;
import '../../../providers/recognition_providers.dart';
import '../../../providers/second_opinion_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/youtube_providers.dart' show downloadsProvider;
import '../../../services/online/enrich/second_opinion.dart';
import '../../shell/shazam_share.dart' show openSearchWith;
import '../../shell/shell_nav.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_tile.dart';
import '../../widgets/confirm.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/section_header.dart';
import '../../widgets/track_row.dart';
import '../library/second_opinion_log_screen.dart';
import '../settings/report_issue_screen.dart';
import 'activity_log_entry.dart';
import 'activity_sheet.dart';
import 'log_area_chips.dart';
import 'log_row.dart';
import 'log_sections.dart';
import 'log_states.dart';
import 'proposals_screen.dart';
import '../../widgets/day_label.dart';

part 'enrich_round_screen.dart';
part 'log_detail.dart';
part 'log_job_detail.dart';
part 'log_pending_box.dart';

/// What the app has done in the last 30 days: «Da guardare» first, then the days.
/// On a wide window the line picked is shown in a side panel.
class ActivityLogScreen extends ConsumerStatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  ConsumerState<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends ConsumerState<ActivityLogScreen> {
  static const _panelWidth = 400.0;

  LogArea _area = LogArea.all;

  /// Days whose downloads are shown one by one (the day is a key that outlives a new download).
  final _open = <DateTime>{};
  int? _selectedId;

  /// Wide: the row picked if it is still shown, else the first one shown.
  LogRow? _selected(LogSections sections) {
    final shown = [...sections.attention, for (final d in sections.days) ...d.rows];
    return shown.firstWhereOrNull((r) => r.entry.id == _selectedId) ?? shown.firstOrNull;
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(ref.read(activityLogProvider.notifier).prune);
  }

  /// [day] is null for a «Da guardare» row, which is never grouped.
  void _tap(LogRow row, DateTime? day, bool wide) {
    if (wide) setState(() => _selectedId = row.entry.id);
    if (row.group.isNotEmpty && day != null) {
      setState(() => _open.contains(day) ? _open.remove(day) : _open.add(day));
    } else if (!wide) {
      _showDetail(row.entry);
    }
  }

  void _showDetail(LogEntry e) => ShellNav.open<void>(context, LogDetailPage(e));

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

  void _loadMore() => Future.microtask(ref.read(activityLogProvider.notifier).loadMore);

  /// Lines of this area still on disk: the only case where more is really coming.
  bool _coming(ActivityLogState log) =>
      log.hasMore &&
      (log.counts[_area] ?? 0) > log.entries.where((e) => _area == LogArea.all || e.area == _area).length;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    final log = ref.watch(activityLogProvider);
    final sections = groupLogSections(log.entries, _area, log.attention);
    // A filter may show nothing of the first page: read on until it does (only while it has lines left).
    if (sections.days.isEmpty && log.entries.isNotEmpty && log.error == null && _coming(log)) {
      _loadMore();
    }
    final sel = wide ? _selected(sections) : null;
    final list = CustomScrollView(slivers: _slivers(log, sections, wide, sel));
    return Scaffold(
      appBar: CcAppBar(
        contentWidth: PageFrame.maxWidth,
        title: l.activityLog,
        actions: [
          IconButton(
            key: const ValueKey('log-clear'),
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: l.logClearMenu,
            onPressed: log.entries.isEmpty ? null : _clear,
          ),
        ],
      ),
      body: PageFrame(
        child: !wide
            ? list
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: list),
                  const VerticalDivider(width: 1),
                  SizedBox(
                    width: _panelWidth,
                    child: sel == null
                        ? EmptyState(icon: Icons.receipt_long_rounded, message: l.logPickEntry)
                        : LogDetail(sel.entry, key: ValueKey(sel.entry.id), group: sel.group),
                  ),
                ],
              ),
      ),
    );
  }

  List<Widget> _slivers(ActivityLogState log, LogSections sections, bool wide, LogRow? sel) {
    final l = context.l10n;
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.cc.textMuted);
    final whole = logWholeState(context, ref, log);
    Widget box(Widget child) => SliverToBoxAdapter(child: child);
    return [
      box(Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
        child: Text(l.logLead, style: muted),
      )),
      box(const LogPendingBox()),
      box(const LogImportsLink()),
      if (whole != null)
        box(whole)
      else ...[
        box(LogAreaChips(selected: _area, onSelected: (a) => setState(() => _area = a))),
        ..._lines(log, sections, wide, sel),
        box(Padding(
          padding: const EdgeInsets.all(CcDims.margin).withDock(context),
          child: Text(l.logRetention, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted)),
        )),
      ],
    ];
  }

  List<Widget> _lines(ActivityLogState log, LogSections sections, bool wide, LogRow? sel) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.fromMillisecondsSinceEpoch(nowMs());
    final days = sections.days;
    final coming = _coming(log);
    return [
      if (days.isEmpty && sections.attention.isEmpty && !coming)
        SliverToBoxAdapter(child: LogAreaEmpty(_area, onShowAll: () => setState(() => _area = LogArea.all))),
      if (sections.attention.isNotEmpty)
        _section(l.logAttention, sections.attention.length, sections.attention, null, wide, sel),
      for (final (i, day) in days.indexed)
        _section(
          dayLabel(l, locale, day.day, now),
          day.rows.fold(0, (a, r) => a + (r.group.isEmpty ? 1 : r.group.length)),
          day.rows,
          day.day,
          wide,
          sel,
          onEnd: i == days.length - 1 && log.hasMore && log.error == null ? _loadMore : null,
        ),
      if (log.hasMore && (coming || log.error != null)) SliverToBoxAdapter(child: LogPageFooter(failed: log.error != null)),
    ];
  }

  Widget _section(
    String label,
    int count,
    List<LogRow> rows,
    DateTime? day,
    bool wide,
    LogRow? sel, {
    VoidCallback? onEnd,
  }) => SliverMainAxisGroup(
    slivers: [
      PinnedHeaderSliver(child: LogSectionHeader(label, count)),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
        sliver: SliverList.builder(
          itemCount: rows.length,
          itemBuilder: (_, i) {
            if (i == rows.length - 1) onEnd?.call();
            final row = rows[i];
            return LogRowTile(
              key: ValueKey((day, row.entry.id ?? row.entry)),
              row: row,
              expanded: _open.contains(day),
              selected: wide ? sel != null && identical(sel.entry, row.entry) : null,
              onTap: () => _tap(row, day, wide),
            );
          },
        ),
      ),
    ],
  );
}
