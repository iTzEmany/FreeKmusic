import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';

/// The «Altre opzioni» box: dashed outline, one row per advanced screen of the page.
class SettingsMoreBox extends StatelessWidget {
  const SettingsMoreBox({super.key, required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap24, CcDims.margin, 0),
    child: CustomPaint(
      foregroundPainter: _Dashed(context.cc.textMuted),
      child: Material(
        color: context.cc.surface1,
        borderRadius: BorderRadius.circular(CcDims.rCard),
        clipBehavior: Clip.antiAlias,
        child: Column(children: rows),
      ),
    ),
  );
}

/// One advanced screen: how many settings and the first three names.
class SettingsMoreRow extends StatelessWidget {
  const SettingsMoreRow({super.key, required this.id, required this.title, required this.text, required this.names, required this.onTap});

  /// The advanced screen, for the key of the row.
  final String id;
  final String title;
  final String text;
  final List<String> names;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Theme.of(context).textTheme.labelSmall?.copyWith(color: context.cc.text);
    return ListTile(
      key: ValueKey('settings-more-$id'),
      title: Text(title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text),
          if (names.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap8),
              child: Wrap(
                spacing: CcDims.gap6,
                runSpacing: CcDims.gap6,
                children: [
                  for (final name in [...names.take(3), if (names.length > 3) '+${names.length - 3}'])
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.cc.surface3,
                        borderRadius: BorderRadius.circular(CcDims.rChip),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: CcDims.gap2),
                        child: Text(name, style: pill),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _Dashed extends CustomPainter {
  const _Dashed(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(0.5), const Radius.circular(CcDims.rCard)));
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += CcDims.gap10) {
        canvas.drawPath(metric.extractPath(d, d + CcDims.gap6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashed old) => old.color != color;
}
