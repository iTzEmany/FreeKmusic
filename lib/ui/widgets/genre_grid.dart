import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'cc_tile.dart';
import 'genre_sign.dart';

/// A genre cell: [tag] is what [GenreGrid.onSelect] reports and what picks the
/// sign ([genreSignOf]), [label] is its name.
class GenreItem {
  const GenreItem(this.tag, this.label);

  final String tag, label;
}

/// Genres as a uniform sliver grid: a sign and the name on app surfaces. With
/// three columns the sign sits over the name, with two beside it. [columns] (or
/// [wideColumns] on a wide screen) shrink by one at 130 % text and by two at
/// 180 %, never under [minColumns]; cells hold two lines of text. A sliver, so
/// a long list builds only the cells in view.
class GenreGrid extends StatelessWidget {
  const GenreGrid({
    super.key,
    required this.items,
    required this.onSelect,
    this.columns = 3,
    int? wideColumns,
    this.minColumns = 2,
  }) : wideColumns = wideColumns ?? columns;

  final List<GenreItem> items;
  final ValueChanged<String> onSelect;
  final int columns, wideColumns;

  /// Fewest columns at large text.
  final int minColumns;

  static const _signOver = 34.0, _signBeside = 28.0, _lineHeight = 1.25;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final scale = scaler.scale(12) / 12;
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    final base = wide ? wideColumns : columns;
    final cols = (scale < 1.3 ? base : (scale < 1.8 ? base - 1 : base - 2))
        .clamp(minColumns, base);
    // 13 px on the desktop (F-117).
    final fontSize = wide ? 13.0 : 12.0;
    final beside = columns < 3;
    // Two lines of text, plus the sign above them or beside them.
    final text = (scaler.scale(fontSize) * 2 * _lineHeight).ceilToDouble() + 2;
    final cell = beside
        ? (text + CcDims.gap16).clamp(56.0, 200.0)
        : (text + _signOver + CcDims.gap6 + CcDims.gap16).clamp(88.0, 200.0);
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: CcDims.gap8,
          crossAxisSpacing: CcDims.gap8,
          mainAxisExtent: cell,
        ),
        delegate: SliverChildBuilderDelegate(
          childCount: items.length,
          (context, i) => _Cell(items[i], beside: beside, fontSize: fontSize, onSelect: onSelect),
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.item, {required this.beside, required this.fontSize, required this.onSelect});

  final GenreItem item;
  final bool beside;
  final double fontSize;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final sign = GenreSignView(
      genreSignOf(item.tag),
      size: beside ? GenreGrid._signBeside : GenreGrid._signOver,
      color: cc.accentSoft,
    );
    final label = Text(
      item.label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: beside ? TextAlign.start : TextAlign.center,
      style: TextStyle(fontSize: fontSize, height: GenreGrid._lineHeight, fontWeight: FontWeight.w600, color: cc.text),
    );
    return CcTile(
      key: ValueKey('genre-${item.tag}'),
      semanticsLabel: item.label,
      onTap: () => onSelect(item.tag),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: beside ? CcDims.gap10 : CcDims.gap4, vertical: CcDims.gap8),
        child: beside
            ? Row(
                children: [
                  sign,
                  const SizedBox(width: CcDims.gap12),
                  Expanded(child: label),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [sign, const SizedBox(height: CcDims.gap6), label],
              ),
      ),
    );
  }
}
