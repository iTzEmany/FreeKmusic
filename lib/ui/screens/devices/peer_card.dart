import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../share/manual_share.dart' show ButtonSpinner;

/// One action of a device card: the short word on screen, the full sentence for a screen reader.
class DeviceAction {
  const DeviceAction(this.icon, this.label, this.spoken, this.onTap, {this.busy = false});

  final IconData icon;
  final String label, spoken;
  final VoidCallback? onTap;

  /// Under way: a spinner takes the place of the icon.
  final bool busy;
}

/// The actions of a card as outlined pills: in one row when every label has room, else two by two, or one under
/// the other when a word would be broken.
class DeviceActions extends StatelessWidget {
  const DeviceActions(this.actions, {super.key});

  final List<DeviceAction> actions;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    // Whole labels for one row; the longest word for columns, so no word is ever broken.
    var label = 0.0, word = 0.0;
    for (final a in actions) {
      final painter = TextPainter(
        text: TextSpan(text: a.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      label = max(label, painter.width);
      word = max(word, painter.minIntrinsicWidth);
      painter.dispose();
    }
    // Icon, gap, side padding and the outline.
    const around = CcDims.gap18 + CcDims.gap6 + CcDims.gap8 * 2 + CcDims.gap2;
    return LayoutBuilder(
      builder: (context, box) {
        bool fit(int n, double text) => n * (text + around) + (n - 1) * CcDims.gap8 <= box.maxWidth;
        final columns = fit(actions.length, label) ? actions.length : (fit(2, word) ? 2 : 1);
        final width = (box.maxWidth - CcDims.gap8 * (columns - 1)) / columns;
        final cc = context.cc;
        return Wrap(
          spacing: CcDims.gap8,
          runSpacing: CcDims.gap8,
          children: [
            for (final a in actions)
              SizedBox(
                width: width,
                child: OutlinedButton(
                  onPressed: a.onTap,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: cc.textFaint),
                    minimumSize: const Size(0, CcDims.gap48),
                    padding: const EdgeInsets.symmetric(vertical: CcDims.gap8, horizontal: CcDims.gap8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox.square(
                        dimension: CcDims.gap18,
                        child: a.busy
                            ? const Center(child: ButtonSpinner())
                            : Icon(a.icon, size: CcDims.gap18, color: a.onTap == null ? cc.textMuted : cc.accent),
                      ),
                      const SizedBox(width: CcDims.gap6),
                      Flexible(child: Text(a.label, semanticsLabel: a.spoken, textAlign: TextAlign.center)),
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
    this.pair,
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
  final Widget? primary;

  /// «Associa»: beside the name when there is room, under it when a word would be broken.
  final DeviceAction? pair;
  final List<DeviceAction> actions;

  static IconData platformIcon(String p) => switch (p) {
    'android' => Icons.smartphone_rounded,
    'windows' || 'linux' => Icons.computer_rounded,
    _ => Icons.devices_rounded,
  };

  Widget _pairButton() => TextButton(
    onPressed: pair!.onTap,
    child: pair!.busy ? const ButtonSpinner() : Text(pair!.label, semanticsLabel: pair!.spoken),
  );

  bool _fitsBeside(BuildContext context, double width) {
    final theme = Theme.of(context).textTheme;
    double word(String? text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text ?? '', style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final w = painter.minIntrinsicWidth;
      painter.dispose();
      return w;
    }

    final text = [
      word(name, theme.bodyLarge),
      word(status, theme.bodyMedium) + CcDims.gap8 + CcDims.gap6,
      word(detail, theme.labelSmall),
    ].reduce(max);
    // The label of the button never wraps here: its whole width, plus its padding.
    final label = TextPainter(
      text: TextSpan(text: pair!.label, style: theme.labelLarge),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final button = max(label.width + CcDims.gap24, CcDims.gap48);
    label.dispose();
    // Avatar and the gap after it.
    return CcDims.rowCover - CcDims.gap8 + CcDims.gap12 + text + CcDims.gap8 + button <= width;
  }

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final muted = theme.bodyMedium?.copyWith(color: cc.textMuted);
    return Padding(
      padding: const EdgeInsets.only(bottom: CcDims.gap8),
      child: DecoratedBox(
        // Above the sheet's own surface; a device that is off is only outlined.
        decoration: BoxDecoration(
          color: on ? cc.surface2 : null,
          border: on ? null : Border.all(color: cc.textFaint),
          borderRadius: BorderRadius.circular(CcDims.rCard),
        ),
        child: Padding(
          padding: const EdgeInsets.all(CcDims.gap12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, box) {
                  final beside = pair != null && _fitsBeside(context, box.maxWidth);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: CcDims.gap20,
                    backgroundColor: cc.surface3,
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
                  if (beside) _pairButton(),
                ],
              ),
                      if (pair != null && !beside) Align(alignment: Alignment.centerRight, child: _pairButton()),
                    ],
                  );
                },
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
