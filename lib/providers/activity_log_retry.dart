part of 'activity_log_providers.dart';

/// Why «Riprova» is off. [retrying]: the retry is on its way; [inProgress]: the same
/// song is on its way for another reason.
enum RetryBlock { oldRow, noYoutube, retried, retrying, inProgress }

typedef RetryAvailability = ({bool enabled, RetryBlock? block});

enum RetryResult { queued, alreadyThere, failed, refused }

/// Whether a line is one «Riprova» is about.
bool isFailedDownload(LogEntry e) => e.item?.kind == ActivityKind.download && e.failed;

/// False in the builds that cannot download from YouTube.
final logYoutubeProvider = Provider<bool>((_) => kEnableYoutube);

/// «Riprova» of a failed download, through the same paths that downloaded it.
mixin _Retry on Notifier<ActivityLogState> {
  ActivityLogRepository get _repo;
  Future<T?> _run<T>(Future<T> Function() job);
  Future<void> _replace(int id);

  /// Taps being served (a second one is refused at once) and rows retried in this session
  /// (a line held by an open detail may be older than its row).
  final _retrying = <int>{};
  final _retried = <int>{};

  RetryAvailability retryAvailability(LogEntry e) {
    final block = _block(e) ?? (_retrying.contains(e.id) ? RetryBlock.retrying : null);
    return (enabled: block == null, block: block);
  }

  RetryBlock? _block(LogEntry e) {
    final yt = ytResultFromDetail(e.detail);
    final episode = e.detail?['episodeId'];
    if (yt == null && episode is! int) return RetryBlock.oldRow;
    if (yt != null && !ref.read(logYoutubeProvider)) return RetryBlock.noYoutube;
    final live = yt != null
        ? ref.read(downloadsProvider).any((d) => d.result.indexKey == yt.indexKey && _liveStatus(d.status))
        : ref.read(podcastDownloadsProvider).any((d) => d.episodeId == episode && d.active);
    final retried = e.detail?['retried'] == true || _retried.contains(e.id);
    if (live) return retried ? RetryBlock.retrying : RetryBlock.inProgress;
    return retried ? RetryBlock.retried : null;
  }

  static bool _liveStatus(DownloadStatus s) =>
      s == DownloadStatus.queued || s == DownloadStatus.downloading || s == DownloadStatus.waitingRetry;

  /// Puts the download of [e] back in its queue; the outcome is a new line. The old one is
  /// marked, so it leaves «Da guardare».
  Future<RetryResult> retry(LogEntry e) async {
    final id = e.id;
    if (id == null || !_retrying.add(id)) return RetryResult.refused;
    try {
      // The row as it is now: it may be gone («Svuota») or retried meanwhile.
      final row = await _run(() async => (await _repo.byIds([id])).firstOrNull);
      if (row == null || !ref.mounted) return RetryResult.refused;
      final entry = LogEntry.fromRow(row);
      if (_block(entry) != null) return RetryResult.refused;
      var result = RetryResult.queued;
      final yt = ytResultFromDetail(entry.detail);
      if (yt != null) {
        final index = ref.read(downloadIndexProvider).value;
        final onDisk = index != null && await index.containsOnDisk(yt.id, source: yt.source);
        final tag = entry.detail?['tag'];
        await ref.read(downloadsProvider.notifier).add(yt, tag: tag is String ? tag : null);
        if (onDisk) result = RetryResult.alreadyThere;
      } else {
        ref.read(podcastDownloadsProvider.notifier).add(entry.detail!['episodeId'] as int, row.name);
      }
      _retried.add(id);
      await _run(() async {
        await _repo.setDetail(id, jsonEncode({...?entry.detail, 'retried': true, 'retriedAt': nowMs()}));
        await _replace(id);
      });
      return result;
    } on Object catch (err, st) {
      AppLog.e('download retry failed', err, st);
      return RetryResult.failed;
    } finally {
      _retrying.remove(id);
    }
  }
}
