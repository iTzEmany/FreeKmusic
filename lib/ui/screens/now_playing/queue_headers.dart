part of 'queue_sheet.dart';

/// «Senza rete: N brani su M disponibili»: the tracks the player can still reach.
class QueueOfflineBanner extends StatelessWidget {
  const QueueOfflineBanner({super.key, required this.count, required this.total});

  final int count, total;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Container(
      constraints: const BoxConstraints(minHeight: CcDims.gap48),
      margin: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap6),
      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap6),
      decoration: BoxDecoration(
        color: context.cc.bg,
        borderRadius: BorderRadius.circular(CcDims.rCard),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 20, color: context.cc.textMuted),
          const SizedBox(width: CcDims.gap10),
          Expanded(
            child: Text(context.l10n.queueOfflineBanner(count, total), style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    ),
  );
}

/// The one heading of the queue's sections; [trailing] is usually the count.
class _QueueSection extends StatelessWidget {
  const _QueueSection(this.title, {this.tag, this.trailing});

  final String title;
  final String? tag, trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap16, CcDims.margin, CcDims.gap8),
    child: PanelSection(title: title, tag: tag, trailing: trailing),
  );
}
