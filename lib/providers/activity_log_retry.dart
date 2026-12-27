part of 'activity_log_providers.dart';

/// Why «Riprova» is off. [retrying]: the retry is on its way; [inProgress]: the same
/// song is on its way for another reason.
enum RetryBlock { oldRow, noYoutube, retried, retrying, inProgress }

typedef RetryAvailability = ({bool enabled, RetryBlock? block});

/// [gone]: the episode is no longer there.
enum RetryResult { queued, alreadyThere, failed, refused, gone }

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

  /// Retried rows whose outcome has not come yet, with the job they wait for. Stored as `pending`,
  /// so that after a kill the next start makes them retryable again.
  final _pending = <int, String>{};

  static String _episodeJob(int id) => 'ep:$id';

  /// The job of [c] ended and wrote its own line: the retried ones it came from stay retried.
  void _settleRetry(ActivityItem c) {
    if (_pending.isEmpty) return;
    final job = switch (c.ref) {
      DownloadRef(:final id) => ref.read(downloadsProvider).firstWhereOrNull((d) => d.id == id)?.result.indexKey,
      PodcastDownloadRef(:final episodeId) => _episodeJob(episodeId),
      ImportRef() || TransferRef() || null => null,
    };
    for (final id in [for (final e in _pending.entries) if (e.value == job) e.key]) {
      _pending.remove(id);
      _run(() => _repo.settleRetry(id)); // logs its own failure
    }
  }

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
  /// marked, so it leaves «Da guardare»; a retry that queued nothing marks nothing.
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
      String? job;
      final yt = ytResultFromDetail(entry.detail);
      if (yt != null) {
        final index = ref.read(downloadIndexProvider).value;
        final onDisk = index != null && await index.containsOnDisk(yt.id, source: yt.source);
        final tag = entry.detail?['tag'];
        final promoted =
            await ref.read(downloadsProvider.notifier).add(yt, tag: tag is String ? tag : null);
        if (onDisk) {
          result = RetryResult.alreadyThere;
        } else if (!promoted) {
          // Disk full while moving it from the stream cache: nothing was queued.
          final queued = ref.read(downloadsProvider).any((d) => d.result.indexKey == yt.indexKey && _liveStatus(d.status));
          if (!queued) return RetryResult.failed;
          job = yt.indexKey;
        }
      } else {
        final episode = entry.detail!['episodeId'] as int;
        if (await ref.read(podcastRepositoryProvider).episodeById(episode) == null) return RetryResult.gone;
        ref.read(podcastDownloadsProvider.notifier).add(episode, row.name);
        job = _episodeJob(episode);
      }
      _retried.add(id);
      if (job != null) _pending[id] = job;
      await _run(() async {
        await _repo.setDetail(id,
            jsonEncode({...?entry.detail, 'retried': true, 'retriedAt': nowMs(), if (job != null) 'pending': true}));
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
