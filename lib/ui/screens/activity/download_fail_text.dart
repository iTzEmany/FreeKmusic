import '../../../core/online/yt_types.dart' show YtErrorKind;
import '../../../core/podcast/podcast_models.dart' show PodcastErrorKind;
import '../../../l10n/app_localizations.dart';
import '../podcast/podcast_error_text.dart' show podcastErrorText;
import '../youtube/yt_error_label.dart' show ytErrorLabel;

/// Why the download of a line failed and what to do; null when the line has no cause.
/// [update] are the steps that bring yt-dlp up to date (none where the app does it alone).
({String cause, List<String> how})? downloadFailText(
  AppLocalizations l,
  Map<String, Object?>? detail, {
  List<String> update = const [],
}) {
  final reason = detail?['reason'];
  if (detail?['kindOf'] == 'podcast' && detail?['fromYt'] != true) {
    final k = PodcastErrorKind.values.asNameMap()[reason];
    if (k == null) return null;
    final online = k == PodcastErrorKind.network || k == PodcastErrorKind.offline;
    return (cause: podcastErrorText(l, k), how: [if (online) l.logHowOnline]);
  }
  final k = YtErrorKind.values.asNameMap()[reason];
  if (k == null) return null;
  return (
    cause: ytErrorLabel(l, k),
    how: switch (k) {
      YtErrorKind.network => [l.logHowOnline],
      YtErrorKind.rateLimited => [l.logHowWait],
      YtErrorKind.toolMissing || YtErrorKind.toolOutdated || YtErrorKind.changed => update,
      YtErrorKind.unavailable || YtErrorKind.internal => const [],
    },
  );
}
