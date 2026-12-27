import 'package:material_ui/material_ui.dart';

/// The circular arrow with its seconds: Material has no «15», so it is drawn
/// from the replay arrow, mirrored for the jump ahead.
class SkipIcon extends StatelessWidget {
  const SkipIcon({super.key, required this.forward, required this.size});

  final bool forward;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Transform.flip(flipX: forward, child: Icon(Icons.replay_rounded, size: size)),
        // Part of the drawing: it does not grow with the text size.
        Transform.translate(
          offset: Offset(0, size * 0.06),
          child: Text(
            forward ? '30' : '15',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: size * 0.28,
              fontWeight: FontWeight.w800,
              fontVariations: const [FontVariation.weight(800)],
              color: IconTheme.of(context).color,
            ),
          ),
        ),
      ],
    ),
  );
}
