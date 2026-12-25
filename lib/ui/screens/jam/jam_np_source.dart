import 'dart:math';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_providers.dart';
import '../../../services/audio/play_queue.dart' show PlayRepeat;
import '../../../services/jam/jam_models.dart';
import '../../theme/tokens.dart';
import '../../widgets/show_msg.dart';
import '../now_playing/np_source.dart';
import 'jam_command.dart';
import 'jam_outputs_sheet.dart';

/// The shared queue on the Jam's clock: every command goes to the Jam, never to
/// the local player. Speed, heart, karaoke mic, «Riprendi da…» and the local
/// volume are not Jam things, so they are not drawn.
class JamNpSource extends NpSource {
  const JamNpSource({
    required this.jam,
    required this.ctrl,
    required this.position,
    required this.onSeek,
    this.unsupported = const {},
  });

  /// Commands the host does not know: their buttons are gone.
  final Set<JamCommandType> unsupported;

  final JamState jam;
  final JamController ctrl;
  final ValueChanged<Duration> onSeek;

  @override
  final ValueListenable<Duration> position;

  @override
  Set<NpCap> get caps => const {NpCap.sleepTimer, NpCap.shuffleRepeat, NpCap.bars};

  @override
  Duration duration(WidgetRef ref) => Duration(milliseconds: jam.current?.durationMs ?? 0);

  @override
  bool playing(WidgetRef ref) => jam.playing;

  @override
  bool loading(WidgetRef ref) => false;

  // Nothing playing: the three buttons are disabled.
  @override
  VoidCallback? previous(BuildContext context, WidgetRef ref) =>
      jam.current == null ? null : () => _previous(context);

  @override
  VoidCallback? playPause(BuildContext context, WidgetRef ref) => jam.current == null
      ? null
      : () => sendJamCommand(context, ctrl, jam.playing ? const JamCommand.pause() : const JamCommand.play());

  @override
  VoidCallback? next(BuildContext context, WidgetRef ref) =>
      jam.current == null ? null : () => sendJamCommand(context, ctrl, const JamCommand.next());

  @override
  void seek(WidgetRef ref, Duration to) => onSeek(to);

  /// One shot: it reorders what is coming and never stays lit.
  @override
  Widget? shuffleButton(BuildContext context, Widget player) {
    if (unsupported.contains(JamCommandType.shuffle)) return null;
    final l = context.l10n;
    final off = jam.mode == JamMode.together;
    return IconButton(
      tooltip: off ? l.jamShuffleTogether : l.shuffle,
      onPressed: off ? null : () => _mode(context, JamCommand.shuffle(Random().nextInt(1 << 31))),
      // Room of the dot under the two-state buttons, so the icons line up.
      icon: Padding(
        padding: const EdgeInsets.only(bottom: CcDims.gap6),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.shuffle_rounded, size: 28, color: context.cc.textMuted),
            if (off)
              Transform.rotate(
                angle: pi / 4,
                child: Container(key: const ValueKey('jam-shuffle-off'), width: 32, height: 2, color: context.cc.textMuted),
              ),
          ],
        ),
      ),
    );
  }

  /// Off → all → one; «Insieme» has no «all».
  @override
  ({PlayRepeat mode, VoidCallback cycle})? repeat(BuildContext context, WidgetRef ref) {
    if (unsupported.contains(JamCommandType.repeat)) return null;
    final next = switch (jam.rep) {
      JamRepeat.off => jam.mode == JamMode.together ? JamRepeat.one : JamRepeat.all,
      JamRepeat.all => JamRepeat.one,
      JamRepeat.one => JamRepeat.off,
    };
    return (
      mode: PlayRepeat.values.byName(jam.rep.name),
      cycle: () => _mode(context, JamCommand.repeat(next)),
    );
  }

  Future<void> _mode(BuildContext context, JamCommand cmd) async {
    final l = context.l10n;
    final r = await ctrl.sendMode(cmd);
    if (!context.mounted) return;
    if (r.gone) return showMsg(context, l.jamHostTooOld);
    tellJamError(context, l, r.error);
  }

  @override
  String devicesLabel(BuildContext context, {required bool jam}) => context.l10n.jamOutputsShort;

  @override
  VoidCallback openDevices(BuildContext context) => () => JamOutputsSheet.show(context);

  /// «Indietro»: like the other commands, tells when the speaker is away.
  Future<void> _previous(BuildContext context) async {
    final l = context.l10n;
    final err = await ctrl.previous();
    if (context.mounted) tellJamError(context, l, err);
  }
}
