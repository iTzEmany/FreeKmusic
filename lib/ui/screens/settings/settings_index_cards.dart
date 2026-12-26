import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';

/// One card of the settings index.
class SettingsCard {
  const SettingsCard({
    required this.id,
    required this.icon,
    required this.title,
    required this.summary,
    required this.onTap,
    this.selected = false,
  });

  final String id;
  final IconData icon;
  final String title;

  /// Empty while it is not known.
  final String summary;
  final VoidCallback onTap;
  final bool selected;
}

/// The index as a grid of cards, two columns where they fit; an odd last card takes the whole row.
class SettingsIndexCards extends StatelessWidget {
  const SettingsIndexCards(this.cards, {super.key});

  final List<SettingsCard> cards;

  static const _twoColumns = 320.0;
  static const _gap = CcDims.gap10;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // With large text two cards side by side would break the words.
      final columns = box.maxWidth >= _twoColumns && MediaQuery.textScalerOf(context).scale(1) <= 1.3 ? 2 : 1;
      return Column(
        spacing: _gap,
        children: [
          for (var i = 0; i < cards.length; i += columns)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: _gap,
                children: [for (final card in cards.skip(i).take(columns)) Expanded(child: _Card(card))],
              ),
            ),
        ],
      );
    },
  );
}

class _Card extends StatelessWidget {
  const _Card(this.card);

  final SettingsCard card;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(CcDims.rCard);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: card.selected,
        child: Material(
          key: ValueKey('settings-card-${card.id}'),
          color: card.selected ? cc.surface2 : cc.surface1,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: card.selected ? cc.accent : Theme.of(context).dividerColor),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: card.onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 112),
              child: Padding(
                padding: const EdgeInsets.all(CcDims.gap14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(card.icon, color: cc.accentSoft),
                    const SizedBox(height: CcDims.gap12),
                    Text(card.title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    if (card.summary.isNotEmpty) ...[
                      const SizedBox(height: CcDims.gap4),
                      Text(
                        card.summary,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: cc.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
