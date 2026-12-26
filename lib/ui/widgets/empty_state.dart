import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n_ext.dart';
import '../theme/tokens.dart';

/// Quiet empty view: icon, text and optional action at the top left.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.help,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String message;
  final String? help;
  final String? actionLabel;
  final VoidCallback? onAction, onSecondary;
  final String? secondaryLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap24, CcDims.margin, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32, color: context.cc.textMuted),
            const SizedBox(height: CcDims.gap8),
            Text(message, style: theme.titleSmall),
            if (help != null) ...[
              const SizedBox(height: CcDims.gap4),
              Text(help!, style: theme.bodyMedium),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: CcDims.gap16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
            if (secondaryLabel != null) ...[
              const SizedBox(height: CcDims.gap8),
              OutlinedButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// «Nessun risultato per “x”» with «Cancella ricerca».
class NoResultsState extends StatelessWidget {
  const NoResultsState({super.key, required this.query, required this.onClear});

  final String query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.search_off_rounded,
    message: context.l10n.noResultsFor(query),
    actionLabel: context.l10n.clearSearch,
    onAction: onClear,
  );
}
