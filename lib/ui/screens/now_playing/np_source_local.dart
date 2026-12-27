import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/radio_providers.dart' show radioLinkProvider;
import '../../../providers/player_streams.dart' show audioHandlerProvider, durationProvider, isPlayingProvider, repeatProvider, streamLoadingProvider;
import '../../../services/audio/play_queue.dart' show PlayRepeat;
import 'np_source.dart';

/// This device's own queue. [radio]: no shuffle, repeat or karaoke. [episode]:
/// the two skips instead of them.
class LocalNpSource extends NpSource {
  const LocalNpSource({this.radio = false, this.episode = false});

  final bool radio;
  final bool episode;

  @override
  Set<NpCap> get caps => radio
      ? const {NpCap.speed, NpCap.heart, NpCap.sleepTimer, NpCap.resumeHere, NpCap.bars, NpCap.volume}
      : episode
      ? const {NpCap.speed, NpCap.skip, NpCap.heart, NpCap.sleepTimer, NpCap.resumeHere, NpCap.bars, NpCap.volume}
      : const {
          NpCap.speed, NpCap.heart, NpCap.shuffleRepeat, NpCap.sleepTimer,
          NpCap.resumeHere, NpCap.karaokeMic, NpCap.bars, NpCap.volume,
        };

  @override
  VoidCallback skip(WidgetRef ref, {required bool forward}) {
    final h = ref.read(audioHandlerProvider);
    return forward ? h.fastForward : h.rewind;
  }

  @override
  bool lost(WidgetRef ref) => radio && ref.watch(radioLinkProvider).value?.retryAt != null;

  // Not the toggle: during the wait that one pauses.
  @override
  VoidCallback retry(BuildContext context, WidgetRef ref) => ref.read(audioHandlerProvider).play;

  @override
  ValueListenable<Duration>? get position => null;

  @override
  Duration duration(WidgetRef ref) => ref.watch(durationProvider).value ?? Duration.zero;

  @override
  bool playing(WidgetRef ref) => ref.watch(isPlayingProvider).value ?? false;

  @override
  bool loading(WidgetRef ref) => ref.watch(streamLoadingProvider).value ?? false;

  @override
  VoidCallback previous(BuildContext context, WidgetRef ref) => ref.read(playerControllerProvider).previous;

  @override
  VoidCallback playPause(BuildContext context, WidgetRef ref) => ref.read(playerControllerProvider).togglePlayPause;

  @override
  VoidCallback next(BuildContext context, WidgetRef ref) => ref.read(playerControllerProvider).next;

  @override
  void seek(WidgetRef ref, Duration to) => ref.read(playerControllerProvider).seek(to);

  @override
  Widget shuffleButton(BuildContext context, Widget player) => player;

  @override
  ({PlayRepeat mode, VoidCallback cycle}) repeat(BuildContext context, WidgetRef ref) => (
    mode: ref.watch(repeatProvider).value ?? PlayRepeat.off,
    cycle: ref.read(playerControllerProvider).cycleRepeat,
  );

  @override
  String devicesLabel(BuildContext context, {required bool jam}) =>
      jam ? context.l10n.devicesJamShort : context.l10n.devicesTitle;

  @override
  VoidCallback? openDevices(BuildContext context) => null;
}
