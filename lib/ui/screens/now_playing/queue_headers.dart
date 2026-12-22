part of 'queue_sheet.dart';

/// «Senza rete: N brani disponibili»: the tracks the player can still reach.
class QueueOfflineBanner extends StatelessWidget {
  const QueueOfflineBanner({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Padding(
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
