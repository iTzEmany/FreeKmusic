import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Section title in lists and Home, with an optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.actionLabel,
    this.onAction,
    this.count,
    this.actionSemantics,
    this.subtitle,
  });

  final String title;

  /// Small muted text right after the title («Dicembre»).
  final String? subtitle;

  /// Small muted text at the end of the line («12 brani»).
  final String? count;
  final String? actionLabel;

  /// Spoken name of the action when the visible word alone is ambiguous («Riproduci» on several blocks).
  final String? actionSemantics;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    // At large text the title takes the lines it needs instead of being cut.
    final large = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    // At least 48 dp, so the action button fits inside and «Tutti» never grows the header.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: CcDims.sectionHeaderHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
        child: Row(
        children: [
          Expanded(
            // Only the title is the heading: the count and the action stay apart.
            child: Semantics(
              header: true,
              container: true,
              // One text, so that the subtitle is cut before the title.
              child: Text.rich(
                TextSpan(
                  text: title,
                  children: [
                    if (subtitle != null)
                      TextSpan(
                        text: '  $subtitle',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: context.cc.textMuted,
                        ),
                      ),
                  ],
                ),
                maxLines: large ? null : 2,
                overflow: large ? null : TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          if (count != null)
            Text(
              count!,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.cc.textMuted,
              ),
            ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              child: actionSemantics == null
                  ? Text(actionLabel!)
                  : Semantics(label: actionSemantics, excludeSemantics: true, child: Text(actionLabel!)),
            ),
        ],
      ),
      ),
    );
  }
}
