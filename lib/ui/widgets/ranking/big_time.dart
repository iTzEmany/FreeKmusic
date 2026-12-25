import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';

/// «42 h 18 min»: digits big, the unit words small and muted.
class BigTime extends StatelessWidget {
  const BigTime(this.time, {super.key, this.size = 48});

  final String time;
  final double size;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
            fontSize: size,
            fontWeight: FontWeight.w800,
            height: 1,
          ),
          children: [
            for (final m in RegExp(r'\d+|\D+').allMatches(time))
              TextSpan(
                text: m[0],
                style: RegExp(r'\d').hasMatch(m[0]!)
                    ? null
                    : TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: context.cc.textMuted,
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
