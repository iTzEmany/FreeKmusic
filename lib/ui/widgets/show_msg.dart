import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n_ext.dart';
import '../../services/jam/jam_models.dart' show JamAddResult;
import '../theme/tokens.dart';
import 'broken_ring_painter.dart';

/// The one snackbar: replaces the current one and the queue, fixed duration.
/// [persist] keeps an action snackbar longer ([CcTiming.msgLong]); none stays forever (D-541). Safe after an `await` (does nothing if [context] is gone).
void showMsg(
  BuildContext context,
  String text, {
  SnackBarAction? action,
  bool persist = false,
}) {
  if (!context.mounted) return;
  showMsgOn(
    ScaffoldMessenger.of(context),
    text,
    action: action,
    persist: persist,
  );
}

/// The confirmation of a queue add. [r] is what a Jam did with [wanted] tracks (null: no Jam,
/// all went in); a full Jam says so instead of confirming (D-194), any other failure says it failed.
void showQueued(
  BuildContext context,
  JamAddResult? r, {
  int wanted = 1,
  String? ok,
}) {
  if (!context.mounted) return;
  final l = context.l10n;
  final added = r?.added;
  showMsg(
    context,
    added == null || added >= wanted
        ? ok ?? l.addedToQueue
        : added > 0
        ? l.jamAdded(added)
        : r!.full
        ? l.jamFull
        : l.jamAddFailed,
  );
}

/// Same as [showMsg] with a messenger captured earlier: for messages shown
/// after the dialog or sheet that owned the context has closed.
void showMsgOn(
  ScaffoldMessengerState messenger,
  String text, {
  SnackBarAction? action,
  bool persist = false,
  Duration? duration,
}) => showSnackOn(messenger, text, action: action, persist: persist, duration: duration);

/// [showMsgOn] that gives the controller back (to follow how the snackbar closes).
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSnackOn(
  ScaffoldMessengerState messenger,
  String text, {
  SnackBarAction? action,
  bool persist = false,
  Duration? duration,
  Widget? extra,
}) {
  final d =
      duration ??
      (action == null
          ? CcTiming.msg
          : persist
          ? CcTiming.msgLong
          : CcTiming.msgAction);
  messenger.clearSnackBars();
  return messenger.showSnackBar(
    SnackBar(
      content: CcSnackContent(text, d, extra: extra),
      action: action,
      // Never Flutter's persist: every snackbar times out (D-541). With TalkBack on,
      // Flutter itself still keeps one with an action until it is used.
      persist: false,
      duration: d,
    ),
  );
}

const _ringSize = 18.0;
const _snackEnter = CcMotion.sheet; // Flutter's snackbar entrance: its timer starts after it

/// A snackbar's text with the countdown at its end: a thin accent ring that empties
/// clockwise over [duration], with a dot trailing its moving end at a small gap (the «pallino», like the
/// tab dot). Same [duration] as the SnackBar. Not read by TalkBack; with animations
/// off the ring stays full.
class CcSnackContent extends StatelessWidget {
  const CcSnackContent(this.text, this.duration, {super.key, this.extra});

  /// A second control beside the snackbar's one action.
  final Widget? extra;
  final String text;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final color = context.cc.accent;
    final ring = MediaQuery.disableAnimationsOf(context)
        ? CustomPaint(painter: BrokenRingPainter(progress: 1, color: color))
        : TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: 0),
            duration: duration + _snackEnter,
            curve: Interval(
              _snackEnter.inMilliseconds /
                  (duration + _snackEnter).inMilliseconds,
              1,
            ),
            builder: (_, t, _) => CustomPaint(painter: BrokenRingPainter(progress: t, color: color)),
          );
    return Row(
      children: [
        Expanded(child: Text(text)),
        ?extra,
        const SizedBox(width: CcDims.gap12),
        ExcludeSemantics(
          child: SizedBox(
            key: const ValueKey('snack-ring'),
            width: _ringSize,
            height: _ringSize,
            child: ring,
          ),
        ),
      ],
    );
  }
}
