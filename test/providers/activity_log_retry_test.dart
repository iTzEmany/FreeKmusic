// «Riprova» of a failed download (269.6) and the failed read of the Registro (269.10).
import 'dart:async';
import 'dart:convert';

import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/activity_log_repository.dart';
import 'package:codecore/providers/activity_log_providers.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/download_log_detail.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _result = YtResult(
    id: 'abc', title: 'Uno', channel: 'C', duration: null, source: MediaSource.youtube, webpageUrl: 'https://youtu.be/abc');

class _Downloads extends DownloadsNotifier {
  final added = <(YtResult, String?)>[];
  bool failing = false;
  Completer<void>? hold;

  @override
  List<DownloadItem> build() => const [];

  @override
  Future<bool> add(YtResult r, {String? tag}) async {
    if (failing) throw StateError('queue');
    added.add((r, tag));
    await hold?.future;
    return false;
  }

  void put(DownloadStatus s) => state = [DownloadItem(id: 7, result: _result, status: s)];
}

class _Episodes extends PodcastDownloadsNotifier {
  final added = <(int, String)>[];
  @override
  List<EpisodeDownload> build() => const [];
  @override
  void add(int episodeId, String title) => added.add((episodeId, title));
}

class _BrokenRepo extends ActivityLogRepository {
  _BrokenRepo(super.db);
  bool broken = true;
  @override
  Future<List<ActivityLogRow>> page({required int limit, ({int at, int id})? before}) =>
      broken ? Future.error(StateError('db')) : super.page(limit: limit, before: before);
}

void main() {
  late AppDatabase db;
  late ActivityLogRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ActivityLogRepository(db);
  });
  tearDown(() => db.close());

  ProviderContainer container({bool youtube = true, ActivityLogRepository? broken}) {
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      if (broken != null) activityLogRepositoryProvider.overrideWithValue(broken),
      downloadsProvider.overrideWith(_Downloads.new),
      podcastDownloadsProvider.overrideWith(_Episodes.new),
      downloadIndexProvider.overrideWith((ref) => Completer<Never>().future),
      logYoutubeProvider.overrideWithValue(youtube),
      activityProvider.overrideWithValue(const ActivityState([], [])),
    ]);
    addTearDown(c.dispose);
    c.listen(activityLogProvider, (_, _) {});
    return c;
  }

  Future<int> row(Map<String, Object?>? detail, {String name = 'Uno'}) => repo.add(
      at: DateTime.now().millisecondsSinceEpoch,
      kind: 'download',
      name: name,
      failed: true,
      detail: detail == null ? null : jsonEncode(detail));

  final failed = downloadDetail(const DownloadItem(
      id: 1, result: _result, status: DownloadStatus.failed, error: YtErrorKind.network, tag: 'addto:4'));

  Future<(ActivityLogNotifier, LogEntry)> loaded(ProviderContainer c) async {
    await pumpEventQueue(times: 100);
    return (c.read(activityLogProvider.notifier), c.read(activityLogProvider).entries.single);
  }

  test('retry queues the same request once, marks the line and takes it out of «Da guardare»', () async {
    await row(failed);
    final c = container();
    final (log, e) = await loaded(c);
    final downloads = c.read(downloadsProvider.notifier) as _Downloads;
    downloads.hold = Completer<void>();
    expect(c.read(activityLogProvider).attention, hasLength(1));

    final first = log.retry(e);
    final second = log.retry(e); // a double tap
    expect(await second, RetryResult.refused);
    downloads.hold!.complete();
    expect(await first, RetryResult.queued);
    await pumpEventQueue(times: 100);

    final (r, tag) = downloads.added.single;
    expect((r.id, r.source, r.webpageUrl, tag), ('abc', MediaSource.youtube, 'https://youtu.be/abc', 'addto:4'));
    final state = c.read(activityLogProvider);
    expect(state.attention, isEmpty);
    expect(state.entries.single.detail!['retried'], true);
    expect(log.retryAvailability(e).block, RetryBlock.retried, reason: 'also for the line held before');
    expect(await log.retry(e), RetryResult.refused);
    downloads.put(DownloadStatus.downloading);
    expect(log.retryAvailability(state.entries.single).block, RetryBlock.retrying);
  });

  test('off with its reason: old line, no YouTube, same song already going', () async {
    await row(null);
    var c = container();
    var (log, e) = await loaded(c);
    expect(log.retryAvailability(e).block, RetryBlock.oldRow);
    expect(await log.retry(e), RetryResult.refused);

    await repo.clear();
    await row(failed);
    c = container(youtube: false);
    (log, e) = await loaded(c);
    expect(log.retryAvailability(e).block, RetryBlock.noYoutube);

    c = container();
    (log, e) = await loaded(c);
    (c.read(downloadsProvider.notifier) as _Downloads).put(DownloadStatus.queued);
    expect(log.retryAvailability(e).block, RetryBlock.inProgress);
    expect(await log.retry(e), RetryResult.refused);
  });

  test('a queue that throws leaves the line as it was; a cleared line does nothing', () async {
    await row(failed);
    final c = container();
    final (log, e) = await loaded(c);
    final downloads = c.read(downloadsProvider.notifier) as _Downloads..failing = true;
    expect(await log.retry(e), RetryResult.failed);
    expect(log.retryAvailability(e).enabled, isTrue);
    await repo.clear();
    downloads.failing = false;
    expect(await log.retry(e), RetryResult.refused);
    expect(downloads.added, isEmpty);
  });

  test('an episode goes back to the podcast queue', () async {
    await row({'kindOf': 'podcast', 'episodeId': 9, 'reason': 'offline'}, name: 'Puntata');
    final c = container();
    final (log, e) = await loaded(c);
    expect(await log.retry(e), RetryResult.queued);
    expect((c.read(podcastDownloadsProvider.notifier) as _Episodes).added, [(9, 'Puntata')]);
  });

  test('a failed read says so instead of loading for ever; «Riprova» reads again', () async {
    await row(failed);
    final broken = _BrokenRepo(db);
    final c = container(broken: broken);
    await pumpEventQueue(times: 100);
    var s = c.read(activityLogProvider);
    expect((s.loaded, s.error != null, s.entries.length), (true, true, 0));
    broken.broken = false;
    await c.read(activityLogProvider.notifier).reload();
    s = c.read(activityLogProvider);
    expect((s.error, s.entries.length, s.attentionCount), (null, 1, 1));
  });
}
