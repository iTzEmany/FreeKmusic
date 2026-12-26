import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';

/// A row with a single choice (mockup B): the current value on the right of the title; under it, with
/// the hint, when it does not fit or the text is very large.
class SettingsValueTile extends StatelessWidget {
  const SettingsValueTile({super.key, required this.title, required this.value, this.hint, required this.onTap});

  final String title;
  final String value;
  final String? hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.cc.textMuted);
      final scaler = MediaQuery.textScalerOf(context);
      final painter = TextPainter(
        text: TextSpan(text: value, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      // The mockup gives the value at most 46 % of the row.
      final right = scaler.scale(10) < 20 && painter.width <= box.maxWidth * 0.46;
      painter.dispose();
      final under = [if (!right) value, ?hint];
      return ListTile(
        title: Text(title),
        subtitle: under.isEmpty
            ? null
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final t in under) Text(t)]),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: CcDims.gap4,
          children: [if (right) Text(value, style: style), const Icon(Icons.chevron_right_rounded)],
        ),
        onTap: onTap,
      );
    },
  );
}
