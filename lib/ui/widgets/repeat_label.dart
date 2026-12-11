import '../../l10n/app_localizations.dart';
import '../../services/audio/play_queue.dart' show PlayRepeat;

/// Repeat button name with its state, for the tooltip and screen readers (F-706).
String repeatModeLabel(AppLocalizations l, PlayRepeat r) => switch (r) {
  PlayRepeat.off => l.repeatModeOff,
  PlayRepeat.all => l.repeatModeAll,
  PlayRepeat.one => l.repeatModeOne,
};
