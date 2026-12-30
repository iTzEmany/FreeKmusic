import 'package:flutter/foundation.dart' show kDebugMode;
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show BoxHitTestResult, RenderMetaData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_log.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/history_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/track_ops.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/alpha_scroller.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/clip_under_pinned.dart';
import '../../widgets/confirm.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/show_msg.dart';
import '../library/all_tracks_screen.dart';
import '../settings/settings_screen.dart';
import '../stats/stats_screen.dart';
import 'history_calendar.dart';
import 'history_list.dart';
import 'history_month_sheet.dart';
import 'history_week_strip.dart';
import '../../widgets/day_label.dart';
import '../settings/log_export_tile.dart' show exportDiagnostics;

/// Width of the computer's left column: search and calendar.
const _sideWidth = 340.0;

/// What was listened to: a calendar of the month (a week once the list is scrolled), a search and the listens
/// day by day, in blocks of 200. On a computer the calendar stays on the left.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  final _view = GlobalKey(), _strip = GlobalKey(), _below = GlobalKey(), _bar = GlobalKey();

  /// The day under the week strip.
  final _topDay = ValueNotifier<DateTime?>(null);

  /// The calendar's month (today's when null) and the day tapped on it.
  DateTime? _month, _selected;
  String _query = '';

  /// How far the calendar shrinks into the strip, and the strip's height (phone layout only).
  double _collapse = 0, _stripHeight = 0, _stripTitle = 0, _width = 0;

  HistoryBlocksNotifier get _notifier => ref.read(historyBlocksProvider.notifier);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      _maybeMore();
      WidgetsBinding.instance.addPostFrameCallback((_) => _findTopDay());
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    _topDay.dispose();
    super.dispose();
  }

  /// A failed block waits for «Riprova» ([HistoryBlocksNotifier.loadMore] holds it back).
  void _maybeMore() {
    if (mounted && _scroll.hasClients && _scroll.position.extentAfter < 600) _notifier.loadMore();
  }

  void _findTopDay() {
    if (!mounted) return;
    final view = _view.currentContext?.findRenderObject();
    final strip = _strip.currentContext?.findRenderObject();
    if (view is! RenderBox || strip is! RenderBox || !strip.attached) return;
    final y = strip.localToGlobal(Offset(0, strip.size.height), ancestor: view).dy + 1;
    final hit = BoxHitTestResult();
    view.hitTest(hit, position: Offset(view.size.width / 2, y));
    for (final entry in hit.path) {
      final target = entry.target;
      if (target is RenderMetaData && target.metaData is DateTime) {
        final day = target.metaData as DateTime;
        if (day == _topDay.value) return;
        _topDay.value = day;
        // Another week's title can take one line more or less at a large text size.
        if (_measureStripTitle() != _stripTitle) setState(() {});
        return;
      }
    }
  }

  double _measureStripTitle() => CalendarSizes.title(
      context, _width, weekTitle(context, _topDay.value ?? _selected ?? ref.read(todayProvider)), buttons: 1);

  void _moveTo(double offset) {
    if (!_scroll.hasClients) return;
    final to = math.min(offset, _scroll.position.maxScrollExtent);
    if (to == _scroll.offset) return;
    final duration = ccDuration(context, CcMotion.sheet);
    if (duration == Duration.zero) {
      _scroll.jumpTo(to);
    } else {
      _scroll.animateTo(to, duration: duration, curve: CcMotion.curveIn);
    }
  }

  Future<void> _showDay(DateTime day) async {
    final today = ref.read(todayProvider);
    setState(() {
      _selected = day;
      _month = monthOf(day);
    });
    _topDay.value = null;
    await (day == today ? _notifier.toNewest() : _notifier.jumpToDay(day));
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The day's title goes to the top: past the calendar, the legend and the statistics row.
      final below = _below.currentContext?.size?.height ?? 0;
      // On a short page the search scrolls away too.
      final bar = _scroll.hasClients && shortViewport(context, _scroll.position.viewportDimension)
          ? _bar.currentContext?.size?.height ?? 0
          : 0;
      _moveTo(_collapse == 0 ? 0 : _collapse + below + bar);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  Future<void> _showMonth(DateTime month) async {
    final today = ref.read(todayProvider);
    setState(() {
      _month = month;
      _selected = null;
    });
    _topDay.value = null;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    await (month == monthOf(today) ? _notifier.toNewest() : _notifier.jumpToMonth(month.year, month.month));
  }

  Future<void> _pickMonth(DateTime shown) async {
    final month = await showMonthSheet(context,
        shown: shown, first: ref.read(historyFirstProvider).value, today: ref.read(todayProvider));
    if (month != null && mounted) await _showMonth(month);
  }

  void _onQuery(String text) {
    final query = text.trim();
    // A search looks at everything, not only before the day jumped to.
    if (_query.isEmpty && query.isNotEmpty && (ref.read(historyBlocksProvider).value?.until != null)) {
      _notifier.toNewest();
    }
    setState(() {
      _query = query;
      _month = _selected = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _notifier.search(query);
  }

  void _clearSearch() {
    _search.clear();
    _onQuery('');
  }

  Future<void> _clear() async {
    final l = context.l10n;
    final ok = await showConfirm(context,
        title: l.historyClearTitle, body: l.historyClearBody, confirmLabel: l.historyClear, destructive: true);
    if (!ok || !mounted) return;
    try {
      await ref.read(trackOpsProvider).clearHistory();
    } on Object catch (e, st) {
      AppLog.e('history: clear failed', e, st);
      if (mounted) showMsg(context, l.historyActionFailed);
      return;
    }
    if (!mounted) return;
    setState(() => _month = _selected = null);
    showMsg(context, l.historyCleared);
    await _notifier.toNewest(); // a day jumped to would keep the calendar over nothing
  }

  Future<void> _remove(List<int> playIds) async {
    if (!mounted) return;
    final l = context.l10n;
    // Kept here: «Annulla» works after the screen is gone.
    final ops = ref.read(trackOpsProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final rows = await ops.removeListens(playIds);
      if (!mounted || rows.isEmpty) return;
      showUndoSnack(context, l.historyRemoved(rows.length), () async {
        try {
          final back = await ops.restoreListens(rows);
          if (back < rows.length && messenger.mounted) showMsgOn(messenger, l.historyUndoGone);
        } on Object catch (e, st) {
          AppLog.e('history: undo failed', e, st);
          if (messenger.mounted) showMsgOn(messenger, l.historyActionFailed);
        }
      });
    } on Object catch (e, st) {
      AppLog.e('history: remove failed', e, st);
      if (messenger.mounted) showMsgOn(messenger, l.historyActionFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final history = ref.watch(historyBlocksProvider);
    return Scaffold(
      appBar: CcAppBar(
        contentWidth: PageFrame.maxWidth,
        title: l.historyTitle,
        actions: [
          IconButton(
            tooltip: l.historyClear,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: (history.value?.entries ?? const []).isEmpty && ref.watch(historyFirstProvider).value == null
                ? null
                : _clear,
          ),
        ],
      ),
      body: _body(history),
    );
  }

  Widget _body(AsyncValue<HistoryBlocks> history) {
    final l = context.l10n;
    if (history.hasError && !history.isLoading) {
      return PageFrame.list(
        child: LoadError(
          history.error!,
          history.stackTrace!,
          message: l.historyReadError,
          help: l.logReadFailedHelp,
          icon: Icons.error_outline_rounded,
          onRetry: () => _notifier.reload(),
          secondaryLabel: kDebugMode ? null : l.exportLog,
          onSecondary: () => exportDiagnostics(context, ref),
        ),
      );
    }
    final blocks = history.value;
    if (blocks != null && blocks.entries.isEmpty && blocks.query.isEmpty && blocks.until == null && _query.isEmpty) {
      return PageFrame.list(child: _empty());
    }
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth >= CcDims.wideBreakpoint ? _wide(blocks) : _narrow(blocks, box.maxWidth),
    );
  }

  Widget _empty() {
    final l = context.l10n;
    final on = ref.watch(settingsProvider.select((s) => s.recordHistory));
    return EmptyState(
      icon: Icons.history_rounded,
      message: on ? l.historyEmptyTitle : l.historyOff,
      help: on ? l.historyEmptyHelp : null,
      actionLabel: on ? l.openAllTracks : l.openPlaybackSettings,
      onAction: on
          ? () => ShellNav.open<void>(context, const AllTracksScreen())
          : () => ShellNav.open<void>(
              context,
              Scaffold(
                appBar: CcAppBar(compactTitle: true, title: l.settingsMoreTitle(l.settingsPagePlayback)),
                body: const SettingsPageView(SettingsPage.playback, advanced: SettingsAdvanced.av2),
              ),
            ),
    );
  }

  Widget _narrow(HistoryBlocks? blocks, double width) {
    final today = ref.watch(todayProvider);
    final month = _month ?? monthOf(today);
    final searching = _query.isNotEmpty;
    final titleHeight = CalendarSizes.title(context, width, HistoryCalendar.titleOf(context, month));
    final full = HistoryCalendar.heightOf(context, month, titleHeight);
    _width = width;
    _stripTitle = _measureStripTitle();
    _stripHeight = HistoryWeekStrip.heightOf(context, _stripTitle);
    _collapse = searching ? 0 : full - _stripHeight;
    return _scrollView(
      blocks,
      topInset: () => searching ? 0 : _stripHeight,
      slivers: [
        PageSearchSliver(child: _searchBar()),
        if (!searching) ...[
          SliverPersistentHeader(
            pinned: true,
            delegate: _CalendarHeader(
              max: full,
              min: _stripHeight,
              calendar: _calendar(month, today, titleHeight),
              strip: ValueListenableBuilder(
                key: _strip,
                valueListenable: _topDay,
                builder: (context, day, _) => HistoryWeekStrip(
                  day: day ?? _selected ?? today,
                  today: today,
                  first: ref.watch(historyFirstProvider).value,
                  selected: _selected,
                  titleHeight: _stripTitle,
                  onDay: _showDay,
                  onTitle: () => _pickMonth(monthOf(day ?? today)),
                  onOpen: () => _moveTo(0),
                ),
              ),
            ),
          ),
        ],
        ...clipUnderPinned([
          if (!searching) SliverToBoxAdapter(child: _belowCalendar(month, today)),
          ..._list(blocks, today),
        ]),
      ],
    );
  }

  Widget _wide(HistoryBlocks? blocks) {
    final today = ref.watch(todayProvider);
    final month = _month ?? monthOf(today);
    _collapse = _stripHeight = 0;
    final titleHeight = CalendarSizes.title(context, _sideWidth, HistoryCalendar.titleOf(context, month));
    return PageFrame(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: _sideWidth,
            child: SingleChildScrollView(
              padding: EdgeInsets.zero.withDock(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _searchBar(),
                  if (_query.isEmpty) ...[_calendar(month, today, titleHeight), _belowCalendar(month, today)],
                ],
              ),
            ),
          ),
          VerticalDivider(width: 1, color: context.cc.separator),
          Expanded(child: _scrollView(blocks, slivers: _list(blocks, today))),
        ],
      ),
    );
  }

  Widget _searchBar() => PageSearchBar(
    key: _bar,
    controller: _search,
    hint: context.l10n.historySearchHint,
    onQuery: _onQuery,
    debounce: Duration.zero, // the history's own debounce holds the read back
  );

  Widget _calendar(DateTime month, DateTime today, double titleHeight) => HistoryCalendar(
    month: month,
    today: today,
    first: ref.watch(historyFirstProvider).value,
    totals: ref.watch(historyMonthProvider((y: month.year, m: month.month))).value ?? const {},
    selected: _selected,
    titleHeight: titleHeight,
    onDay: _showDay,
    onMonth: _showMonth,
    onTitle: () => _pickMonth(month),
  );

  Widget _belowCalendar(DateTime month, DateTime today) {
    final locale = Localizations.localeOf(context).toString();
    final name = (month.year == today.year ? DateFormat.MMMM(locale) : DateFormat.yMMMM(locale)).format(month);
    return Column(
      key: _below,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CalendarLegend(),
        TextButton.icon(
          onPressed: () => ShellNav.open<void>(context, StatsScreen(month: month)),
          icon: const Icon(Icons.bar_chart_rounded),
          label: Text(context.l10n.historyStatsOf(name)),
        ),
      ],
    );
  }

  /// The slivers under the search and the calendar.
  List<Widget> _list(HistoryBlocks? blocks, DateTime today) {
    final l = context.l10n;
    // A new search still shows the old answer until its own arrives.
    if (blocks == null || (_query.isNotEmpty && blocks.query != _query && blocks.entries.isEmpty)) {
      return const [SliverToBoxAdapter(child: SizedBox(height: CcDims.shortViewport, child: RowsLoading()))];
    }
    if (blocks.entries.isEmpty && blocks.query.isNotEmpty) {
      return [
        SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.search_off_rounded,
            message: l.historyNoResults(blocks.query),
            help: l.historyNoResultsHelp,
            secondaryLabel: l.clearSearch,
            onSecondary: _clearSearch,
          ),
        ),
      ];
    }
    final selected = _selected;
    final silent = selected != null &&
        blocks.query.isEmpty &&
        ref.watch(historyMonthProvider((y: selected.year, m: selected.month))
            .select((v) => v.hasValue && !v.requireValue.containsKey(selected)));
    return [
      if (silent)
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HistoryDayHeader(title: dayLabel(context.l10n, Localizations.localeOf(context).toString(), selected, today), subtitle: l.historyNoListens),
              Padding(
                padding: const EdgeInsets.all(CcDims.margin),
                child: Text(l.historyNoListensDay, style: Theme.of(context).textTheme.bodyMedium),
              ),
            ],
          ),
        ),
      ...historyDaySlivers(
        context,
        ref,
        entries: blocks.entries,
        today: today,
        selected: selected,
        query: blocks.query,
        compact: ref.watch(settingsProvider.select((s) => s.compactMode)),
        onRemove: _remove,
      ),
      SliverToBoxAdapter(child: HistoryFooter(blocks: blocks, onRetry: () => _notifier.loadMore(retry: true))),
    ];
  }

  Widget _scrollView(HistoryBlocks? blocks, {required List<Widget> slivers, double Function()? topInset}) =>
      NotificationListener<ScrollMetricsNotification>(
        // A block that does not fill the page asks for the next one without a scroll.
        onNotification: (_) {
          _maybeMore();
          return false;
        },
        child: AlphaScroller(
          controller: _scroll,
          itemCount: blocks?.entries.length ?? 0,
          topInset: topInset,
          child: CustomScrollView(
            key: _view,
            controller: _scroll,
            slivers: [...slivers, SliverToBoxAdapter(child: SizedBox(height: context.dockInset))],
          ),
        ),
      );
}

/// The calendar, shrinking into the week strip as the list scrolls.
class _CalendarHeader extends SliverPersistentHeaderDelegate {
  const _CalendarHeader({required this.max, required this.min, required this.calendar, required this.strip});

  final double max, min;
  final Widget calendar, strip;

  @override
  double get maxExtent => max;

  @override
  double get minExtent => min;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: Material(
      type: MaterialType.transparency,
      child: shrinkOffset >= max - min - 0.5
          ? strip
          : ClipRect(
              child: OverflowBox(alignment: Alignment.bottomCenter, minHeight: max, maxHeight: max, child: calendar),
            ),
    ),
  );

  @override
  bool shouldRebuild(_CalendarHeader old) => true;
}
