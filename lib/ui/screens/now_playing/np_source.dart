import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../services/audio/play_queue.dart' show PlayRepeat;

/// A control of the player that not every source has; a missing one is not drawn.
enum NpCap { speed, heart, shuffleRepeat, sleepTimer, resumeHere, karaokeMic, bars, volume, skip }

/// What the player's widgets read and command: the local queue or the Jam.
/// The getters take a [WidgetRef] so each widget watches only what it draws.
abstract class NpSource {
  const NpSource();

  Set<NpCap> get caps;

  /// The source's clock; null: the seek row follows the local player itself.
  ValueListenable<Duration>? get position;
  Duration duration(WidgetRef ref);
  bool playing(WidgetRef ref);
  bool loading(WidgetRef ref);

  /// Null disables the button.
  VoidCallback? previous(BuildContext context, WidgetRef ref);
  VoidCallback? playPause(BuildContext context, WidgetRef ref);
  VoidCallback? next(BuildContext context, WidgetRef ref);
  void seek(WidgetRef ref, Duration to);

  /// With [NpCap.shuffleRepeat]; null: that button is not drawn. [player]: the
  /// local player's button (handed in: a source must not import it).
  Widget? shuffleButton(BuildContext context, Widget player);
  ({PlayRepeat mode, VoidCallback cycle})? repeat(BuildContext context, WidgetRef ref);

  /// With [NpCap.skip]: 15 s back or 30 s ahead.
  VoidCallback? skip(WidgetRef ref, {required bool forward}) => null;

  /// A live stream that is down and waits to try again: ▶ becomes «Riprova».
  bool lost(WidgetRef ref) => false;

  /// What «Riprova» does.
  VoidCallback? retry(BuildContext context, WidgetRef ref) => playPause(context, ref);

  /// The bottom row's left button.
  String devicesLabel(BuildContext context, {required bool jam});
  /// Null: the devices sheet.
  VoidCallback? openDevices(BuildContext context);
}
