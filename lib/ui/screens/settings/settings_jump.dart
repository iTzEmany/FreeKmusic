import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';

/// One jump to a row, from a search result: it runs once, so going back to the page does not
/// repeat it. A new pick is a new object, so the same result jumps again.
class SettingsJump {
  SettingsJump(this.id);

  /// The id of the registry entry.
  final String id;
  bool done = false;
}

/// Scrolls to [child] and lights it up when it gets a [jump] not run yet.
class HighlightOnJump extends StatefulWidget {
  const HighlightOnJump({super.key, required this.jump, required this.child, this.over = false});

  /// Null for every row but the one to reach.
  final SettingsJump? jump;
  final Widget child;

  /// The child paints its own panels, which would hide a background: tint over it.
  final bool over;

  /// Share of the accent behind a lit row.
  static const tint = 0.14;

  @override
  State<HighlightOnJump> createState() => _HighlightOnJumpState();
}

class _HighlightOnJumpState extends State<HighlightOnJump> {
  Timer? _timer;
  bool _on = false;

  @override
  void initState() {
    super.initState();
    _take();
  }

  @override
  void didUpdateWidget(HighlightOnJump old) {
    super.didUpdateWidget(old);
    _take();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _take() {
    final jump = widget.jump;
    if (jump == null || jump.done) return;
    jump.done = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _on = true);
      _timer?.cancel();
      _timer = Timer(CcTiming.highlight, () => setState(() => _on = false));
      Scrollable.ensureVisible(context, alignment: 0.4, duration: ccDuration(context, CcMotion.page));
    });
  }

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final buttons = Theme.of(context).textButtonTheme;
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: cc.accent.withValues(alpha: _on ? HighlightOnJump.tint : 0)),
      duration: ccDuration(context, CcMotion.page),
      // In a light theme accent text is near 4.5:1 with no tint at all: on it, the text colour.
      child: TextButtonTheme(
        data: _on && cc.isLight
            ? TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: cc.text).merge(buttons.style))
            : buttons,
        child: widget.child,
      ),
      builder: (_, color, child) => widget.over
          ? DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(color: color), child: child)
          // A Material, not a box: the ink of the row stays visible on it.
          : Material(color: color, child: child),
    );
  }
}
