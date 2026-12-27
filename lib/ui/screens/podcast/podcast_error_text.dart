import '../../../core/podcast/podcast_models.dart';
import '../../../l10n/app_localizations.dart';

/// Why a podcast operation failed, in words.
String podcastErrorText(AppLocalizations l, PodcastErrorKind kind) => switch (kind) {
  PodcastErrorKind.invalidUrl => l.podcastErrInvalidUrl,
  PodcastErrorKind.tooLarge => l.podcastErrTooLarge,
  PodcastErrorKind.network => l.podcastErrNetwork,
  PodcastErrorKind.offline => l.podcastErrOffline,
  PodcastErrorKind.notFeed => l.podcastErrNotFeed,
  PodcastErrorKind.unsupportedFormat => l.podcastErrUnsupportedFormat,
  PodcastErrorKind.episodeTooLarge => l.podcastErrEpisodeTooLarge,
};
