import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// The badge at the bottom end of a row cover (270): the «+»/check of a song, the heart of a radio. One painter
/// over the cover, no widgets of its own; each glyph is laid out once for all the rows.
class CoverBadgePainter extends CustomPainter {
  const CoverBadgePainter({
    required this.icon,
    required this.color,
    required this.fill,
    required this.size,
    required this.box,
    required this.direction,
    this.margin = 0,
  });

  final IconData icon;
  final Color color, fill;

  /// Glyph and circle.
  final double size, box;

  /// Empty space around the picture inside the painted bounds (a 40 dp cover in its 48 dp target).
  final double margin;
  final TextDirection direction;

  // A handful of glyphs, sizes and theme colours.
  static final _glyphs = <(IconData, double, Color), TextPainter>{};

  TextPainter get _glyph => _glyphs[(icon, size, color)] ??= TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        inherit: false,
        fontSize: size,
        height: 1,
        leadingDistribution: TextLeadingDistribution.even,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        color: color,
      ),
    ),
  )..layout();

  @override
  void paint(Canvas canvas, Size cover) {
    final inset = margin + box / 2 - CcDims.gap4;
    final c = Offset(direction == TextDirection.rtl ? inset : cover.width - inset, cover.height - inset);
    canvas.drawCircle(c, box / 2, Paint()..color = fill);
    final glyph = _glyph;
    glyph.paint(canvas, c - Offset(glyph.width / 2, glyph.height / 2));
  }

  @override
  bool shouldRepaint(CoverBadgePainter old) =>
      old.icon != icon || old.color != color || old.fill != fill || old.size != size || old.box != box || old.direction != direction || old.margin != margin;
}

/// The 48 dp badge of a big cover (album and playlist «+», podcast heart).
class HeaderBadge extends StatelessWidget {
  const HeaderBadge({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: CcDims.gap48,
    height: CcDims.gap48,
    decoration: BoxDecoration(shape: BoxShape.circle, color: context.cc.bg),
    alignment: Alignment.center,
    child: child,
  );
}
