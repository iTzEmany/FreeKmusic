part of 'queue_sheet.dart';

/// «Senza rete: N brani disponibili»: the tracks the player can still reach.
class QueueOfflineBanner extends StatelessWidget {
  const QueueOfflineBanner({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
    child: Row(
      children: [
        Icon(Icons.cloud_off_rounded, size: 18, color: context.cc.textMuted),
        const SizedBox(width: CcDims.gap8),
        Expanded(
          child: Text(context.l10n.queueOfflineBanner(count), style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    ),
  );
}

/// Top of the block's box: «Prossimi in coda» and how many entries it holds.
class _BlockHeader extends StatelessWidget {
  const _BlockHeader({required this.count});

  final String count;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.gap8, CcDims.gap12, CcDims.gap8, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cc.surface2,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(CcDims.rCard),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            CcDims.gap8,
            CcDims.gap12,
            CcDims.gap8,
            CcDims.gap4,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.queueUpNext,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.titleMedium?.copyWith(color: cc.accentSoft),
                ),
              ),
              Text(
                count,
                style: theme.labelSmall?.copyWith(color: cc.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «Simili a «brano»» with the radio tag, and under it the count, or
/// «Cerco i brani simili…» while the first block comes (mockup, D-453).
class _SimilarHeader extends StatelessWidget {
  const _SimilarHeader({
    required this.title,
    required this.loading,
    required this.total,
    required this.owned,
  });

  final String title;
  final bool loading;
  final int total, owned;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap20,
        CcDims.margin,
        CcDims.gap8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.queueSimilarTo(title),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.titleMedium,
                ),
              ),
              Text(l.queueSimilarTag, style: theme.labelSmall),
            ],
          ),
          Text(
            loading
                ? l.queueSimilarSearching
                : l.queueSimilarCount(total, owned),
            style: theme.bodySmall?.copyWith(color: cc.textMuted),
          ),
        ],
      ),
    );
  }
}

class _QueueTitleRow extends StatelessWidget {
  const _QueueTitleRow({
    required this.showTitle,
    required this.hasUpcoming,
    required this.count,
    required this.onClear,
  });

  final bool showTitle;
  final bool hasUpcoming;

  /// «12 brani» after the title: everything that follows the playing entry.
  final String? count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap4,
        CcDims.gap8,
        0,
      ),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    if (showTitle)
                      TextSpan(
                        text: l.queue,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    if (count != null)
                      TextSpan(
                        text: showTitle ? '  $count' : count,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: context.cc.textMuted),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (hasUpcoming)
              TextButton(onPressed: onClear, child: Text(l.queueClear)),
            // Intrinsic width; the cap only guards against overflow.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.5),
              child: TextButton(
                onPressed: () => openSuggestions(context),
                child: Text(
                  l.suggestionsRecentTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
