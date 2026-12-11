import 'package:audio_service/audio_service.dart';
import 'package:flutter/widgets.dart' show Locale;

import '../../l10n/app_localizations.dart';

/// The notification buttons with their labels in the app language. The handler
/// runs outside the widget tree, so the language is looked up, not inherited.
class MediaControlLabels {
  const MediaControlLabels({
    required this.previous,
    required this.play,
    required this.pause,
    required this.next,
  });

  /// The package's own buttons (English labels): the default until the app sets its language.
  static const defaults = MediaControlLabels(
    previous: MediaControl.skipToPrevious,
    play: MediaControl.play,
    pause: MediaControl.pause,
    next: MediaControl.skipToNext,
  );

  static final _cache = <String, MediaControlLabels>{};

  /// Built once per language; an unsupported code falls back to Italian.
  factory MediaControlLabels.forLanguage(String language) {
    final code = AppLocalizations.supportedLocales.any((l) => l.languageCode == language) ? language : 'it';
    return _cache.putIfAbsent(code, () {
      final l = lookupAppLocalizations(Locale(code));
      return MediaControlLabels(
        previous: MediaControl.skipToPrevious.copyWith(label: l.previousTrack),
        play: MediaControl.play.copyWith(label: l.play),
        pause: MediaControl.pause.copyWith(label: l.pause),
        next: MediaControl.skipToNext.copyWith(label: l.nextTrack),
      );
    });
  }

  final MediaControl previous;
  final MediaControl play;
  final MediaControl pause;
  final MediaControl next;
}
