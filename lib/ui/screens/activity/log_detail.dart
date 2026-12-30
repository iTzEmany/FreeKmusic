part of 'activity_log_screen.dart';

/// The detail on a phone: a page over the Registro, following the row as it changes.
class LogDetailPage extends ConsumerWidget {
  const LogDetailPage(this.entry, {super.key, this.group = const []});

  final LogEntry entry;
  final List<LogEntry> group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final id = entry.id;
    final live = id == null
        ? null
        : ref.watch(activityLogProvider.select(
            (s) => s.entries.firstWhereOrNull((e) => e.id == id) ?? s.attention.firstWhereOrNull((e) => e.id == id)));
    final shown = live ?? entry;
    final text = logText(l, shown);
    // When the heading below already is the title, the bar only names the screen.
    final title = group.isNotEmpty || logObject(l, shown, text) == text.title ? l.activityLog : text.title;
    return Scaffold(
      appBar: CcAppBar(contentWidth: CcDims.listWidth, title: title),
      body: PageFrame.list(child: LogDetail(shown, group: group)),
    );
  }
}

/// The whole line: in the side panel on desktop, in [LogDetailPage] on a phone.
class LogDetail extends ConsumerWidget {
  const LogDetail(this.entry, {super.key, this.group = const []});

  final LogEntry entry;

  /// The finished downloads of a day shown as one row: all of them are listed.
  final List<LogEntry> group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final text = logText(l, entry);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final sources = recogSourcesLine(l, entry.detail);
    final kind = entry.item?.kind;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(CcDims.margin).withDock(context),
      // Full width: a narrow column would be centred, off the margin of the title bar.
      child: SizedBox(width: double.infinity, child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(group.isEmpty ? logObject(l, entry, text) : l.logDlGroup(group.length), style: theme.titleLarge),
          const SizedBox(height: CcDims.gap4),
          Wrap(
            spacing: CcDims.gap8,
            runSpacing: CcDims.gap4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              LogOutcomeLabel(text.outcome),
              Text(DateFormat.yMMMEd(locale).add_Hm().format(entry.at), style: theme.bodySmall?.copyWith(color: cc.textMuted)),
            ],
          ),
          if (group.isNotEmpty)
            ..._songs(context, locale)
          else if (entry.revertible) ...[
            const SizedBox(height: CcDims.gap12),
            CorrectionLines(entry),
            RevertButton(entry),
          ] else if (kind != ActivityKind.download && text.detail.isNotEmpty) ...[
            const SizedBox(height: CcDims.gap12),
            Text(text.detail, style: theme.bodyLarge),
          ],
          if (text.chips.isNotEmpty) ...[
            const SizedBox(height: CcDims.gap12),
            Wrap(spacing: CcDims.gap6, runSpacing: CcDims.gap6, children: [for (final c in text.chips) LogChip(c)]),
          ],
          if (text.why != null) ...[
            LogDetailHeading(l.logCauseTitle),
            Text(text.why!, style: theme.bodyMedium),
          ],
          if (sources != null) ...[
            const SizedBox(height: CcDims.gap12),
            Text(sources, style: theme.bodyMedium),
          ],
          if (text.how.isNotEmpty) ...[
            LogDetailHeading(l.logHowTitle),
            for (final (i, s) in text.how.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: CcDims.gap6),
                child: Text('${i + 1}. $s', style: theme.bodyMedium),
              ),
          ],
          if (group.isEmpty && isFailedDownload(entry)) _RetryBlockView(entry),
          if (group.isEmpty && kind == ActivityKind.secondOpinion) SecondOpinionDetail(entry),
          if (group.isEmpty && kind == ActivityKind.enrichBackground) EnrichRoundDetail(entry, key: ValueKey(entry.id)),
          if (text.tech != null) ...[
            LogDetailHeading(l.logTechTitle),
            // Redacted on screen too: a message may carry a path or an address.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(CcDims.gap12),
              decoration: BoxDecoration(
                color: cc.surface1,
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(CcDims.rGrid),
              ),
              child: SelectableText(redactForReport(ref, text.tech!),
                  style: theme.bodySmall?.copyWith(fontFamily: 'monospace', color: cc.textMuted)),
            ),
          ],
          if (entry.failed || entry.stopped) ...[
            const SizedBox(height: CcDims.gap16),
            OutlinedButton.icon(
              key: const ValueKey('log-report'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => ShellNav.open<void>(
                context,
                ReportIssueScreen(
                  title: redactForReport(ref, group.isEmpty ? text.title : l.logDlGroup(group.length)),
                  details: redactForReport(ref, [text.detail, ?text.why, ?sources, ?text.tech].where((s) => s.isNotEmpty).join('\n')),
                ),
              ),
              icon: const Icon(Icons.bug_report_outlined),
              label: Text(l.reportIssue),
            ),
          ],
        ],
      )),
    );
  }

  List<Widget> _songs(BuildContext context, String locale) {
    final theme = Theme.of(context).textTheme;
    return [
      const SizedBox(height: CcDims.gap12),
      for (final g in group)
        Padding(
          padding: const EdgeInsets.only(top: CcDims.gap6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(g.item?.name ?? '', style: theme.bodyLarge)),
              Text(DateFormat.Hm(locale).format(g.at), style: theme.bodySmall?.copyWith(color: context.cc.textMuted)),
            ],
          ),
        ),
    ];
  }
}

class LogDetailHeading extends StatelessWidget {
  const LogDetailHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: CcDims.gap20, bottom: CcDims.gap4),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: context.cc.textMuted)),
    ),
  );
}

/// «Riprova» with, below, why it is off. A line of an old version offers a search instead.
class _RetryBlockView extends ConsumerWidget {
  const _RetryBlockView(this.entry);

  final LogEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    ref.watch(activityLogProvider);
    ref.watch(downloadsProvider);
    ref.watch(podcastDownloadsProvider);
    final can = ref.read(activityLogProvider.notifier).retryAvailability(entry);
    final old = can.block == RetryBlock.oldRow;
    final name = entry.item?.name ?? '';
    final why = switch (can.block) {
      RetryBlock.oldRow => l.logRetryOld,
      RetryBlock.noYoutube => l.logRetryNoYoutube,
      RetryBlock.retried => l.logRetryDone,
      RetryBlock.inProgress => l.logRetryBusy,
      RetryBlock.retrying || null => null,
    };
    return Padding(
      padding: const EdgeInsets.only(top: CcDims.gap16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!old)
            LogRetryButton(entry, primary: true)
          else if (name.isNotEmpty && ref.watch(searchHasMusicProvider))
            OutlinedButton.icon(
              key: const ValueKey('log-search'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => openSearchWith(context, ref, name),
              icon: const Icon(Icons.search_rounded),
              label: Text(l.logSearchSong),
            ),
          if (why != null)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap6),
              child: Text(why, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.cc.textMuted)),
            ),
        ],
      ),
    );
  }
}
