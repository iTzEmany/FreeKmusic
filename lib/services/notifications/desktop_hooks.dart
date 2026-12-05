import 'dart:ui' show Locale;

import '../../l10n/app_localizations.dart';
import '../releases/release_check_controller.dart' show ReleaseNotifyHook;
import '../releases/release_notification_text.dart';
import 'desktop_notifier.dart';

/// The release hook of the computer: same words as Android, posted through [notifier].
ReleaseNotifyHook desktopReleaseHook(DesktopNotifier notifier, String Function() language) {
  return (fresh) async {
    final text = releaseNotificationText(fresh, lookupAppLocalizations(Locale(language())));
    if (text != null) await notifier.show(title: text.title, body: text.body);
  };
}

/// «3 nuovi episodi» after a podcast round; nothing when no episode is new.
Future<void> notifyNewEpisodes(DesktopNotifier notifier, AppLocalizations l, int count) async {
  if (count <= 0) return;
  await notifier.show(title: l.podcastsNewEpisodesTitle, body: l.podcastsNewEpisodesBody(count));
}
