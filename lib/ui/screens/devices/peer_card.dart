import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';

/// One action of a device card: the short word on screen, the full sentence for a screen reader.
class DeviceAction {
  const DeviceAction(this.icon, this.label, this.spoken, this.onTap);

  final IconData icon;
  final String label, spoken;
  final VoidCallback? onTap;
}

/// The actions of a card in one row, or in two columns when the words would not fit.
class DeviceActions extends StatelessWidget {
  const DeviceActions(this.actions, {super.key});

  final List<DeviceAction> actions;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    // The widest word on screen sets the columns, so no label is ever broken in two.
    var widest = 0.0;
    for (final a in actions) {
      final painter = TextPainter(
        text: TextSpan(text: a.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      widest = max(widest, painter.width);
      painter.dispose();
    }
    return LayoutBuilder(
      builder: (context, box) {
        final tile = max(widest + CcDims.gap4, CcDims.rowCover);
        var columns = ((box.maxWidth + CcDims.gap4) / (tile + CcDims.gap4)).floor().clamp(1, actions.length);
        if (columns == 3 && actions.length == 4) columns = 2;
        final width = (box.maxWidth - CcDims.gap4 * (columns - 1)) / columns;
        return Wrap(
          spacing: CcDims.gap4,
          runSpacing: CcDims.gap4,
          children: [
            for (final a in actions)
              SizedBox(
                width: width,
                child: TextButton(
                  onPressed: a.onTap,
                  style: TextButton.styleFrom(
                    backgroundColor: context.cc.surface2,
                    foregroundColor: context.cc.text,
                    textStyle: style,
                    minimumSize: const Size(0, CcDims.rowCover),
                    padding: const EdgeInsets.symmetric(vertical: CcDims.gap8, horizontal: CcDims.gap2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(CcDims.rCard)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(a.icon, color: a.onTap == null ? context.cc.textMuted : context.cc.accent),
                      const SizedBox(height: CcDims.gap2),
                      Text(a.label, semanticsLabel: a.spoken, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A device: who it is, how it is, and what can be done with it.
class PeerCard extends StatelessWidget {
  const PeerCard({
    super.key,
    required this.icon,
    required this.name,
    this.status,
    this.on = true,
    this.detail,
    this.trailing,
    this.primary,
    this.actions = const [],
  });

  final IconData icon;
  final String name;

  /// How it is now, with a dot: lit when [on].
  final String? status;
  final bool on;

  /// A second muted line: the address of a namesake, or what to do when it is off.
  final String? detail;
  final Widget? trailing, primary;
  final List<DeviceAction> actions;

  static IconData platformIcon(String p) => switch (p) {
    'android' => Icons.smartphone_rounded,
    'windows' || 'linux' => Icons.computer_rounded,
    _ => Icons.devices_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final muted = theme.bodyMedium?.copyWith(color: cc.textMuted);
    return Padding(
      padding: const EdgeInsets.only(bottom: CcDims.gap8),
      child: DecoratedBox(
        decoration: BoxDecoration(color: cc.surface1, borderRadius: BorderRadius.circular(CcDims.rCard)),
        child: Padding(
          padding: const EdgeInsets.all(CcDims.gap12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: CcDims.gap20,
                    backgroundColor: cc.surface2,
                    child: Icon(icon, color: on ? cc.accent : cc.textMuted),
                  ),
                  const SizedBox(width: CcDims.gap12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: theme.bodyLarge?.copyWith(color: on ? cc.text : cc.textMuted)),
                        if (status != null)
                          Text.rich(
                            TextSpan(children: [
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: CcDims.gap6),
                                  child: Icon(on ? Icons.circle : Icons.circle_outlined, size: CcDims.gap8, color: on ? cc.accent : cc.textMuted),
                                ),
                              ),
                              TextSpan(text: status),
                            ]),
                            style: muted,
                          ),
                        if (detail != null) Text(detail!, style: theme.labelSmall?.copyWith(color: cc.textMuted)),
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
              if (primary != null) ...[const SizedBox(height: CcDims.gap8), primary!],
              if (actions.isNotEmpty) ...[const SizedBox(height: CcDims.gap8), DeviceActions(actions)],
            ],
          ),
        ),
      ),
    );
  }
}
