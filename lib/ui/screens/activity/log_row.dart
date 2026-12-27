import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/activity_log_providers.dart';
import '../../../providers/activity_providers.dart' show ActivityKind;
import '../../../providers/podcast_providers.dart' show podcastDownloadsProvider;
import '../../../providers/youtube_providers.dart' show downloadsProvider;
import '../../theme/tokens.dart';
import '../../widgets/cc_tile.dart';
import '../../widgets/show_msg.dart';
import 'activity_log_entry.dart';

/// Shape and word of an outcome: never colour alone.
({IconData icon, String word, Color color}) logStateOf(BuildContext context, LogOutcome o) {
  final l = context.l10n;
  final cc = context.cc;
  return switch (o) {
    LogOutcome.done => (icon: Icons.check_rounded, word: l.logStateDone, color: cc.textMuted),
    LogOutcome.failed => (icon: Icons.error_outline_rounded, word: l.logStateFailed, color: cc.error),
    LogOutcome.stopped => (icon: Icons.stop_rounded, word: l.logStateStopped, color: cc.text),
    LogOutcome.warning => (icon: Icons.warning_amber_rounded, word: l.logStateWarning, color: cc.text),
    LogOutcome.running => (icon: Icons.schedule_rounded, word: l.logStateRunning, color: cc.accentSoft),
  };
}

class LogOutcomeLabel extends StatelessWidget {
  const LogOutcomeLabel(this.outcome, {super.key});

  final LogOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final s = logStateOf(context, outcome);
    final style = Theme.of(context).textTheme.bodyMedium;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(s.icon, size: MediaQuery.textScalerOf(context).scale(16), color: s.color),
        const SizedBox(width: CcDims.gap4),
        Flexible(child: Text(s.word, style: style?.copyWith(color: s.color, fontWeight: FontWeight.w600))),
      ],
    );
  }
}

/// An import that did not end well: its name is the object (the title of [logText] has none).
bool _badImport(LogEntry e, LogText text) =>
    e.event != null && text.outcome != LogOutcome.done && (e.importName ?? '').isNotEmpty;

/// The object of a line: the song or episode of a download, the import that did not end,
/// else the title of [logText].
String logObject(AppLocalizations l, LogEntry e, LogText text) {
  if (_badImport(e, text)) return l.logImport(e.importName!);
  final name = e.item?.name ?? '';
  return e.item?.kind == ActivityKind.download && name.isNotEmpty ? name : text.title;
}

/// The short cause or numbers under the object.
String logShort(LogEntry e, LogText text) {
  if (e.item?.kind == ActivityKind.download && (e.item?.name ?? '').isNotEmpty) return text.cause ?? text.title;
  return text.cause ?? (text.chips.isNotEmpty ? text.chips.join(', ') : text.detail);
}

/// «Riprova» of a failed download; «Riprovo…» while it is on its way.
class LogRetryButton extends ConsumerWidget {
  const LogRetryButton(this.entry, {super.key, this.primary = false});

  final LogEntry entry;

  /// Filled: the main action of the detail.
  final bool primary;

  Future<void> _retry(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final result = await ref.read(activityLogProvider.notifier).retry(entry);
    if (!context.mounted) return;
    if (result == RetryResult.failed) showMsg(context, l.logRetryFailed);
    if (result == RetryResult.gone) showMsg(context, l.logRetryGone);
    if (result == RetryResult.alreadyThere) showMsg(context, l.logRetryAlready);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    ref.watch(activityLogProvider);
    ref.watch(downloadsProvider);
    ref.watch(podcastDownloadsProvider);
    final can = ref.read(activityLogProvider.notifier).retryAvailability(entry);
    final retrying = can.block == RetryBlock.retrying;
    final key = ValueKey('log-retry-${entry.id}');
    final onPressed = can.enabled ? () => _retry(context, ref) : null;
    final icon = Icon(retrying ? Icons.schedule_rounded : Icons.refresh_rounded);
    final label = Text(retrying ? l.logRetrying : l.retry);
    return primary
        ? FilledButton.icon(
            key: key,
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onPressed,
            icon: icon,
            label: label,
          )
        : OutlinedButton.icon(
            key: key,
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onPressed,
            icon: icon,
            label: label,
          );
  }
}

/// One line: circle with the icon of the kind, object, then outcome, cause and time; its
/// actions sit below, outside the tap area of the row.
class LogRowTile extends ConsumerWidget {
  const LogRowTile({
    super.key,
    required this.row,
    required this.onTap,
    this.expanded = false,
    this.selected,
  });

  final LogRow row;
  final VoidCallback onTap;

  /// For a group of downloads: the song names are shown.
  final bool expanded;

  /// Null on a phone (no side panel); else whether the panel shows this line.
  final bool? selected;

  static const _circle = 40.0;
  static const _indent = CcDims.gap8 + _circle + CcDims.gap12;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final e = row.entry;
    final grouped = row.group.isNotEmpty;
    final text = logText(l, e);
    final time = DateFormat.Hm(Localizations.localeOf(context).toLanguageTag());
    final title = grouped ? l.logDlGroup(row.group.length) : logObject(l, e, text);
    final short = grouped ? '' : logShort(e, text);
    final label = [
      logStateOf(context, text.outcome).word,
      title,
      short,
      if (e.revertible)
        l.logCorrectionSem(CorrectionLines.ident(l, e.oldIdent), CorrectionLines.ident(l, e.newIdent)),
      time.format(e.at),
    ].where((s) => s.isNotEmpty).map(_noStop).join('. ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CcTile(
          color: selected == true ? context.cc.surface2 : Colors.transparent,
          onTap: onTap,
          semanticsLabel: label,
          selected: selected,
          minHeight: MediaQuery.textScalerOf(context).scale(64),
          child: _content(context, text, title, short, time.format(e.at)),
        ),
        if (grouped && expanded) ..._songs(context, time),
        ..._actions(context, l),
        const Divider(height: 1),
      ],
    );
  }

  static String _noStop(String s) => s.endsWith('.') ? s.substring(0, s.length - 1) : s;

  Widget _content(BuildContext context, LogText text, String title, String short, String time) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final muted = theme.bodyMedium?.copyWith(color: cc.textMuted);
    final e = row.entry;
    return Padding(
      padding: const EdgeInsets.all(CcDims.gap8),
      child: Row(
        children: [
          CircleAvatar(
            radius: _circle / 2,
            backgroundColor: cc.surface2,
            child: Icon(logKindIcon(e.kind), size: 20, color: text.outcome == LogOutcome.failed ? cc.error : cc.accentSoft),
          ),
          const SizedBox(width: CcDims.gap12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: theme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                if (e.revertible) CorrectionLines(e),
                _underLine(context, text.outcome, short, time, muted),
              ],
            ),
          ),
          const SizedBox(width: CcDims.gap8),
          Icon(Icons.chevron_right_rounded, color: cc.textMuted),
        ],
      ),
    );
  }

  /// Outcome, cause and time as one text that wraps by words.
  Widget _underLine(BuildContext context, LogOutcome outcome, String short, String time, TextStyle? muted) {
    final s = logStateOf(context, outcome);
    // A cause that is a sentence loses its full stop before the comma.
    final cause = _noStop(short);
    return Text.rich(
      TextSpan(
        style: muted,
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: CcDims.gap4),
              child: Icon(s.icon, size: 16, color: s.color),
            ),
          ),
          TextSpan(text: s.word, style: TextStyle(color: s.color, fontWeight: FontWeight.w600)),
          TextSpan(text: [if (cause.isNotEmpty) cause, time].map((t) => ', $t').join()),
        ],
      ),
    );
  }

  List<Widget> _songs(BuildContext context, DateFormat time) {
    final theme = Theme.of(context).textTheme;
    return [
      for (final g in row.group)
        Padding(
          padding: const EdgeInsets.fromLTRB(_indent, 0, CcDims.gap8, CcDims.gap6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(g.item?.name ?? '', style: theme.bodyMedium)),
              Text(time.format(g.at), style: theme.bodySmall?.copyWith(color: context.cc.textMuted)),
            ],
          ),
        ),
    ];
  }

  List<Widget> _actions(BuildContext context, AppLocalizations l) {
    final e = row.entry;
    const style = ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(48, 48)));
    final buttons = [
      if (row.group.isNotEmpty)
        OutlinedButton(style: style, onPressed: onTap, child: Text(expanded ? l.logDlGroupHide : l.logDlGroupShow))
      else ...[
        if (isFailedDownload(e)) _RowRetry(e),
        if (e.revertible) RevertButton(e),
      ],
    ];
    if (buttons.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(_indent, 0, CcDims.gap8, CcDims.gap8),
        child: Wrap(spacing: CcDims.gap8, runSpacing: CcDims.gap4, children: buttons),
      ),
    ];
  }
}

/// In a row «Riprova» is there only while it works or is working; why not is in the detail.
class _RowRetry extends ConsumerWidget {
  const _RowRetry(this.entry);

  final LogEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(activityLogProvider);
    ref.watch(downloadsProvider);
    ref.watch(podcastDownloadsProvider);
    final can = ref.read(activityLogProvider.notifier).retryAvailability(entry);
    return can.enabled || can.block == RetryBlock.retrying ? LogRetryButton(entry) : const SizedBox.shrink();
  }
}
