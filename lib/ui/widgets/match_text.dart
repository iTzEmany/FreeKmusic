import 'package:material_ui/material_ui.dart';

import '../../core/text_utils.dart';
import '../../core/theme/palette.dart' show contrastRatio;
import '../theme/tokens.dart';

/// [Text] with the letters of [highlight] marked by accent colour and underline (not colour
/// only). Screen readers hear the plain text; with no match it is a plain [Text].
class MatchText extends StatelessWidget {
  const MatchText(this.text, this.highlight, {super.key, this.style, this.maxLines, this.overflow});

  final String text;
  final String? highlight;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final ranges = highlight == null ? const <(int, int)>[] : matchRanges(text, highlight!);
    if (ranges.isEmpty) return Text(text, style: style, maxLines: maxLines, overflow: overflow);
    final cc = context.cc;
    // 4.5:1 up to the chips' surface2, where the accent may only reach 3:1.
    final accent = contrastRatio(cc.accentText, cc.surface2) >= 4.5 ? cc.accentText : cc.accentSoft;
    final mark = TextStyle(color: accent, decoration: TextDecoration.underline, decorationColor: accent);
    var done = 0;
    return Text.rich(
      TextSpan(
        children: [
          for (final (start, end) in ranges) ...[
            TextSpan(text: text.substring(done, start)),
            TextSpan(text: text.substring(start, done = end), style: mark),
          ],
          TextSpan(text: text.substring(done)),
        ],
      ),
      semanticsLabel: text,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
