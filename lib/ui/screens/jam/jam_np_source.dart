import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_providers.dart';
import '../../../services/jam/jam_models.dart';
import '../now_playing/np_source.dart';
import 'jam_command.dart';
import 'jam_outputs_sheet.dart';

/// The shared queue on the Jam's clock: every command goes to the Jam, never to
/// the local player. Speed, heart, shuffle, repeat, karaoke mic, «Riprendi da…»
/// and the local volume are not Jam things, so they are not drawn.
class JamNpSource extends NpSource {
  const JamNpSource({required this.jam, required this.ctrl, required this.position, required this.onSeek});

  final JamState jam;
  final JamController ctrl;
  final ValueChanged<Duration> onSeek;

  @override
  final ValueListenable<Duration> position;

  @override
  Set<NpCap> get caps => const {NpCap.sleepTimer, NpCap.bars};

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
