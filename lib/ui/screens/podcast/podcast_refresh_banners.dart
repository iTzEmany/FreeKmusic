import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';

/// A boxed note on top of the Podcast page.
class _Banner extends StatelessWidget {
  const _Banner({required this.title, required this.children, this.error = false});

  final String title;
  final List<Widget> children;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap16, vertical: CcDims.gap12),
      decoration: BoxDecoration(color: cc.surface1, borderRadius: BorderRadius.circular(CcDims.rGrid)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (error) ...[
            Icon(Icons.error_outline_rounded, color: cc.error),
            const SizedBox(width: CcDims.gap12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(title, style: theme.titleSmall), ...children],
            ),
          ),
        ],
      ),
    );
  }
}

/// «Aggiorno i podcast», one show at a time.
class RefreshProgressBanner extends StatelessWidget {
  const RefreshProgressBanner({super.key, required this.done, required this.total, required this.title});

  final int done, total;
  final String title;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return _Banner(
      title: l.activityPodcastRefresh,
      children: [
        Text(
          l.podcastRefreshProgress(done + 1, total, title),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted),
        ),
        const SizedBox(height: CcDims.gap8),
        LinearProgressIndicator(value: done / total),
      ],
    );
  }
}

class FailedRefreshBanner extends StatelessWidget {
  const FailedRefreshBanner({super.key, required this.count, required this.onRetry});

  final int count;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return _Banner(
      error: true,
      title: l.podcastFailingTitle(count),
      children: [
        Text(
          l.podcastFailingHelp(count),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted),
        ),
        const SizedBox(height: CcDims.gap8),
        OutlinedButton(
          key: const ValueKey('retry-failed'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(CcDims.gap48, CcDims.gap48)),
          onPressed: onRetry,
          child: Text(l.retry),
        ),
      ],
    );
  }
}
