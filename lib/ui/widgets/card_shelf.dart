import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'focus_ring_button.dart';
import 'match_text.dart';
import 'section_header.dart';
import 'shelf_scroller.dart';

/// One card of a [CardShelf]: a [CcDims.shelfCard] square picture, two lines of title, one of subtitle.
class ShelfCard {
  const ShelfCard({this.key, required this.cover, required this.title, this.subtitle, required this.onTap, this.onMenu});

  final Key? key;
  final Widget cover;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  /// Long press (null position) and right click.
  final void Function(Offset? at)? onMenu;
}

/// A titled row of cards that scrolls sideways (arrows and wheel on desktop),
/// built only as they show; its height follows the text size and the longest
/// title of the whole row, so it does not jump while scrolling.
class CardShelf extends StatelessWidget {
  const CardShelf({
    super.key,
    required this.title,
    required this.itemCount,
    required this.itemBuilder,
    this.subtitle,
    this.count,
    this.actionLabel,
    this.onAction,
    this.actionSemantics,
    this.highlight,
  });

  final String title;

  /// As in [SectionHeader].
  final String? subtitle, count, actionLabel, actionSemantics;

  /// The searched text, marked in titles and subtitles (see [MatchText]).
  final String? highlight;
  final VoidCallback? onAction;
  final int itemCount;
  final ShelfCard Function(BuildContext context, int index) itemBuilder;

  /// Room for the focus ring around the picture.
  static const _pad = CcDims.gap2;
  static const _titleHeight = 1.25, _subtitleHeight = 1.3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final titleStyle = theme.labelLarge!.copyWith(height: _titleHeight);
    final subtitleStyle = theme.bodySmall!.copyWith(height: _subtitleHeight, color: context.cc.textMuted);
    final scaler = MediaQuery.textScalerOf(context);
    // As [Text] will lay the titles out.
    var measured = DefaultTextStyle.of(context).style.merge(titleStyle);
    if (MediaQuery.boldTextOf(context)) measured = measured.copyWith(fontWeight: FontWeight.bold);
    final painter = TextPainter(maxLines: 1, textScaler: scaler, textDirection: Directionality.of(context));
    var titleLines = 1;
    var hasSubtitle = false;
    // shortcut: reads every card at each build, fine for the dozens of followed shows.
    for (var i = 0; i < itemCount && (titleLines < 2 || !hasSubtitle); i++) {
      final card = itemBuilder(context, i);
      hasSubtitle = hasSubtitle || card.subtitle != null;
      if (titleLines < 2) {
        painter
          ..text = TextSpan(text: card.title, style: measured)
          ..layout(maxWidth: CcDims.shelfCard);
        if (painter.didExceedMaxLines) titleLines = 2;
      }
    }
    painter.dispose();
    final height = CcDims.shelfCard +
        2 * _pad +
        CcDims.gap6 +
        titleLines * (scaler.scale(titleStyle.fontSize!) * _titleHeight).ceil() +
        (hasSubtitle ? (scaler.scale(subtitleStyle.fontSize!) * _subtitleHeight).ceil() : 0) +
        CcDims.gap8;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title,
          subtitle: subtitle,
          count: count,
          actionLabel: actionLabel,
          actionSemantics: actionSemantics,
          onAction: onAction,
        ),
        SizedBox(
          height: height,
          child: ShelfScroller(
            builder: (_, controller) => ListView.separated(
              controller: controller,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: CcDims.margin - _pad),
              itemCount: itemCount,
              separatorBuilder: (_, _) => const SizedBox(width: CcDims.gap8),
              itemBuilder: (context, i) {
                final card = itemBuilder(context, i);
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: CcDims.shelfCard + 2 * _pad,
                    child: FocusRing(
                      radius: BorderRadius.circular(CcDims.rGrid),
                      child: InkWell(
                        key: card.key,
                        borderRadius: BorderRadius.circular(CcDims.rGrid),
                        onTap: card.onTap,
                        onLongPress: card.onMenu == null ? null : () => card.onMenu!(null),
                        onSecondaryTapDown: card.onMenu == null ? null : (d) => card.onMenu!(d.globalPosition),
                        child: Padding(
                          padding: const EdgeInsets.all(_pad),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              card.cover,
                              const SizedBox(height: CcDims.gap6),
                              MatchText(card.title, highlight, style: titleStyle, maxLines: 2, overflow: TextOverflow.ellipsis),
                              if (card.subtitle != null)
                                MatchText(card.subtitle!, highlight,
                                    style: subtitleStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
