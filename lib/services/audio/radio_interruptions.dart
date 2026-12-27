import 'package:audio_service/audio_service.dart' show AudioProcessingState;
// Already in the app through just_audio, which configures the session and holds the focus.
// ignore: depend_on_referenced_packages
import 'package:audio_session/audio_session.dart';

import 'codecore_audio_handler.dart';

/// just_audio pauses on «headphones out» and on an interruption only while it plays: a radio
/// waiting to retry is not playing, and would come back on the speaker or over another app.
Future<void> wireRadioInterruptions(CodecoreAudioHandler handler) async {
  final session = await AudioSession.instance;
  session.becomingNoisyEventStream.listen((_) => holdRadio(handler));
  session.interruptionEventStream.listen((e) {
    if (e.begin && e.type != AudioInterruptionType.duck) holdRadio(handler);
  });
}

/// Pauses a radio that is down or (re)connecting; ▶ connects again. Nothing else is touched.
Future<void> holdRadio(CodecoreAudioHandler handler) async {
  final link = handler.radioLink;
  final down = handler.playbackState.value.processingState == AudioProcessingState.loading;
  if (handler.isRadio && !handler.isPlaying && (link.retryAt != null || link.connecting || down)) {
    await handler.pause();
  }
}
