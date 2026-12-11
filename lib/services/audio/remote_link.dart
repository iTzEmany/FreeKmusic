import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../../data/db/app_database.dart';
import 'media_control_labels.dart';
import 'remote_transport.dart';

/// Hands the system controls to a [RemoteTransport] (a Jam) and shows what it
/// says. Knows nothing of the handler: it gets what it needs through the constructor.
class RemoteLink {
  RemoteLink({
    required this.showItem,
    required this.showState,
    required this.isRadio,
    required this.stopRadioForJam,
    required this.resetIdle,
    required this.forgetPlayOnRestore,
    required this.current,
    required this.toMediaItem,
    required this.publish,
    required this.controlLabels,
  });

  final void Function(MediaItem? item) showItem;
  final void Function(PlaybackState state) showState;
  final bool Function() isRadio;
  final void Function() stopRadioForJam;
  final void Function() resetIdle;
  final void Function() forgetPlayOnRestore;
  final Track? Function() current;
  final MediaItem Function(Track t) toMediaItem;
  final void Function(AudioProcessingState processing) publish;
  final MediaControlLabels Function() controlLabels;

  /// The attached transport, null while the local player owns the controls.
  RemoteTransport? transport;
  StreamSubscription<RemoteStatus>? _sub;

  /// Hands the system controls to [t] (a Jam) until it is detached
  /// with null. The local queue and backend are not touched meanwhile.
  void attach(RemoteTransport? t) {
    _sub?.cancel();
    _sub = null;
    if (t != null && isRadio()) stopRadioForJam();
    transport = t;
    resetIdle();
    forgetPlayOnRestore();
    if (t == null) {
      // Back to what the local player says, not to what the Jam last said.
      final cur = current();
      showItem(cur == null ? null : toMediaItem(cur));
      publish(cur == null ? AudioProcessingState.idle : AudioProcessingState.ready);
      return;
    }
    _show(t.status);
    _sub = t.changes.listen(_show);
  }

  Future<void> cancel() async => _sub?.cancel();

  /// Shows the Jam's current status again (the labels may have changed).
  void reshow() {
    final t = transport;
    if (t != null) _show(t.status);
  }

  void _show(RemoteStatus s) {
    final c = controlLabels();
    showItem(
      s.hasItem
          ? MediaItem(
              id: 'jam',
              title: s.title!,
              artist: s.artist,
              album: s.album,
              duration: s.duration,
            )
          : null,
    );
    showState(
      PlaybackState(
        // Never idle: that would end the system session for the whole Jam.
        processingState: AudioProcessingState.ready,
        playing: s.playing,
        controls: [
          s.playing ? c.pause : c.play,
          if (s.canSkip) c.next,
        ],
        androidCompactActionIndices: s.canSkip ? const [0, 1] : const [0],
        systemActions: const {MediaAction.seek},
        updatePosition: s.position,
        speed: 1,
      ),
    );
  }
}
