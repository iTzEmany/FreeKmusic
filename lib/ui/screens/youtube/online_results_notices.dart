import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/online/yt_types.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/tokens.dart';

String ytErrorText(BuildContext context, YtErrorKind k) {
  final l = context.l10n;
  return switch (k) {
    YtErrorKind.unavailable => l.ytErrUnavailable,
    YtErrorKind.network => l.ytErrNetwork,
    YtErrorKind.changed => l.ytErrChanged,
    YtErrorKind.toolMissing => l.ytErrToolMissing,
    YtErrorKind.rateLimited => l.ytErrRateLimited,
    YtErrorKind.internal => l.ytErrInternal,
    YtErrorKind.toolOutdated => l.ytErrToolOutdated,
  };
}

class OnlineErrorView extends StatelessWidget {
  const OnlineErrorView({super.key, required this.error, required this.retry});

  final Object error;
  final Widget retry;

  @override
  Widget build(BuildContext context) {
    final e = error;
    final text = e is YtException
        ? ytErrorText(context, e.kind)
        : context.l10n.ytErrUnavailable;
    return Padding(
      padding: const EdgeInsets.all(CcDims.gap12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: TextStyle(color: context.cc.error)),
          retry,
        ],
      ),
    );
  }
}

class OnlineLegalNotice extends ConsumerWidget {
  const OnlineLegalNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.margin,
        CcDims.gap4,
        CcDims.margin,
        CcDims.gap8,
      ),
      child: Container(
        padding: const EdgeInsets.all(CcDims.gap12),
        decoration: BoxDecoration(
          color: context.cc.surface1,
          borderRadius: BorderRadius.circular(CcDims.rCard),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                l.ytLegal,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            TextButton(
              onPressed: () => ref
                  .read(settingsProvider.notifier)
                  .update((s) => s.copyWith(ytNoticeSeen: true)),
              child: Text(l.gotIt),
            ),
          ],
        ),
      ),
    );
  }
}

/// The explanation of personal use, opened by the info icon next to «Cerca».
Future<void> showLegalInfo(BuildContext context) {
  final l = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      content: Text(l.ytLegal),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(l.close),
        ),
      ],
    ),
  );
}
