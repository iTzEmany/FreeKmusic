import '../core/online/yt_types.dart';
import '../core/podcast/podcast_models.dart';

enum EpisodeDownloadStatus { queued, downloading, done, failed }

/// One episode on its way (or just arrived) shown in the Activity centre.
class EpisodeDownload {
  const EpisodeDownload({
    required this.episodeId,
    required this.title,
    this.serial = 0,
    this.status = EpisodeDownloadStatus.queued,
    this.progress,
    this.error,
    this.ytError,
  });

  final int episodeId;
  final String title;

  /// Tells two downloads of the same episode apart (for «Pulisci»).
  final int serial;
  final EpisodeDownloadStatus status;

  /// 0..1, null while nobody knows the size.
  final double? progress;
  final PodcastErrorKind? error;

  /// Set when YouTube Music / yt-dlp failed: show `ytErrorText` of it, and offer
  /// «Riprova» only for `network` (or none).
  final YtErrorKind? ytError;

  bool get active =>
      status == EpisodeDownloadStatus.queued ||
      status == EpisodeDownloadStatus.downloading;

  EpisodeDownload copyWith({
    EpisodeDownloadStatus? status,
    double? progress,
    PodcastErrorKind? error,
    YtErrorKind? ytError,
  }) => EpisodeDownload(
    episodeId: episodeId,
    title: title,
    serial: serial,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    error: error ?? this.error,
    ytError: ytError ?? this.ytError,
  );
}
