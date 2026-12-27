part of 'activity_log_screen.dart';

/// Lines listed in a detail; «Vedi i brani» has them all.
const _shown = 50;

Widget _song(BuildContext context, String title, List<String> under, {Widget? cover}) {
  final theme = Theme.of(context).textTheme;
  final text = Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: theme.bodyLarge),
      Text(under.where((s) => s.isNotEmpty).join(', '), style: theme.bodyMedium?.copyWith(color: context.cc.textMuted)),
    ],
  );
  return Padding(
    padding: const EdgeInsets.only(bottom: CcDims.gap8),
    child: cover == null
        ? text
        : Row(children: [cover, const SizedBox(width: CcDims.gap12), Expanded(child: text)]),
  );
}

class _SongCover extends ConsumerWidget {
  const _SongCover(this.trackId);

  final int trackId;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      CoverImage(coverKey: ref.watch(trackCoverKeyProvider(trackId)).value, size: CcDims.rowCover);
}

Widget _openSongs(BuildContext context, Widget page) => Padding(
  padding: const EdgeInsets.only(top: CcDims.gap8),
  child: FilledButton.tonal(
    style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
    onPressed: () => ShellNav.open<void>(context, page),
    child: Text(context.l10n.logOpenSongs),
  ),
);

/// The second opinion as the detail of its line.
class SecondOpinionDetail extends ConsumerWidget {
  const SecondOpinionDetail(this.entry, {super.key});

  final LogEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final done = entry.item?.done ?? 0;
    final log = ref.watch(secondOpinionJobProvider.select((s) => s.log));
    // shortcut: the job keeps one list per session, so the lines of this run are the `done` newest
    // ones up to its time; a run id on each line would be exact.
    final lines = log.where((x) => x.at.millisecondsSinceEpoch <= entry.at.millisecondsSinceEpoch).take(done).toList();
    final review = [for (final x in lines) if (x.kind != SecondOpinionKind.confirmed) x];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LogDetailHeading(l.logResultTitle),
        Text(l.logChipSongsOf(done, entry.item?.total ?? 0), style: theme.bodyMedium),
        if (lines.isEmpty) ...[
          const SizedBox(height: CcDims.gap6),
          Text(l.logSoGone, style: theme.bodyMedium?.copyWith(color: context.cc.textMuted)),
        ] else ...[
          Text(l.logSoResult(lines.length - review.length, review.length), style: theme.bodyMedium),
          if (review.isNotEmpty) LogDetailHeading(l.logSoToReview),
          for (final x in review.take(_shown))
            _song(context, x.title, [x.artist ?? '', SecondOpinionLogScreen.outcome(l, x)], cover: _SongCover(x.trackId)),
        ],
        _openSongs(context, const SecondOpinionLogScreen()),
      ],
    );
  }
}

/// A round of the background completion as the detail of its line.
class EnrichRoundDetail extends ConsumerStatefulWidget {
  const EnrichRoundDetail(this.entry, {super.key});

  final LogEntry entry;

  @override
  ConsumerState<EnrichRoundDetail> createState() => _EnrichRoundDetailState();
}

class _EnrichRoundDetailState extends ConsumerState<EnrichRoundDetail> {
  /// The provider is keyed by the entry object: a reread list must not start it again.
  late final LogEntry _entry = widget.entry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    return AsyncBody(
      value: ref.watch(enrichRoundProvider(_entry)),
      onRetry: () => ref.invalidate(enrichRoundProvider(_entry)),
      data: (round) {
        if (round.updated.isEmpty && round.none.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: CcDims.gap16),
            child: Text(l.enrichRoundGone, style: theme.bodyMedium),
          );
        }
        final added = <String, int>{};
        for (final r in round.updated) {
          added.update(enrichPartLabel(l, r.part), (n) => n + 1, ifAbsent: () => 1);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (added.isNotEmpty) ...[
              LogDetailHeading(l.logGiroAdded),
              Text([for (final a in added.entries) '${a.key}: ${a.value}'].join(', '), style: theme.bodyMedium),
            ],
            if (round.none.isNotEmpty) LogDetailHeading(l.enrichRoundNone),
            for (final r in round.none.take(_shown))
              _song(context, r.track.title, [r.track.artist ?? '', enrichPartLabel(l, r.part)]),
            _openSongs(context, EnrichRoundScreen(entry: _entry)),
          ],
        );
      },
    );
  }
}
