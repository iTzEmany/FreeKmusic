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
    // Fixed height: the 48 dp action button fits inside, so «Tutti» never grows the header.
    return SizedBox(
      height: CcDims.sectionHeaderHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
        child: Row(
        children: [
          Expanded(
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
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
