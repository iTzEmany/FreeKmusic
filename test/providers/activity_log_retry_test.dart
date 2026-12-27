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
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _result = YtResult(
    id: 'abc', title: 'Uno', channel: 'C', duration: null, source: MediaSource.youtube, webpageUrl: 'https://youtu.be/abc');

class _Downloads extends DownloadsNotifier {
  final added = <(YtResult, String?)>[];
  bool failing = false;

  /// The stream cache could not be moved (disk full): nothing is queued.
  bool noSpace = false;
  Completer<void>? hold;

  @override
  List<DownloadItem> build() => const [];

  @override
  Future<bool> add(YtResult r, {String? tag}) async {
    if (failing) throw StateError('queue');
    added.add((r, tag));
    await hold?.future;
    if (!noSpace) put(DownloadStatus.queued); // as the real queue does
    return false;
  }

  void drop() => state = const [];

  void put(DownloadStatus s) => state = [DownloadItem(id: 7, result: _result, status: s)];
}

class _Episodes extends PodcastDownloadsNotifier {
  final added = <(int, String)>[];
  @override
  List<EpisodeDownload> build() => const [];
  @override
  void add(int episodeId, String title) {
    added.add((episodeId, title));
    state = [EpisodeDownload(episodeId: episodeId, title: title, serial: added.length)]; // queued
  }
}

class _BrokenRepo extends ActivityLogRepository {
  _BrokenRepo(super.db);
  bool broken = true;
  @override
  Future<List<ActivityLogRow>> page({required int limit, ({int at, int id})? before}) =>
      broken ? Future.error(StateError('db')) : super.page(limit: limit, before: before);
}

class _Index extends Fake implements DownloadIndex {
  @override
  Future<bool> containsOnDisk(String videoId, {MediaSource source = MediaSource.youtube}) async => true;
}

class _Activity extends Notifier<ActivityState> {
  @override
  ActivityState build() => const ActivityState([], []);
  void set(ActivityState s) => state = s;
}

final _activity = NotifierProvider<_Activity, ActivityState>(_Activity.new);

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
    expect(await log.retry(e), RetryResult.refused);
    for (final s in [DownloadStatus.downloading, DownloadStatus.waitingRetry]) {
      downloads.put(s);
      expect(log.retryAvailability(state.entries.single).block, RetryBlock.retrying, reason: s.name);
    }
    downloads.drop();
    expect(log.retryAvailability(e).block, RetryBlock.retried, reason: 'also for the line held before');
  });

  test('a retry that queues nothing leaves the line in «Da guardare»', () async {
    await row(failed);
    final c = container();
    final (log, e) = await loaded(c);
    (c.read(downloadsProvider.notifier) as _Downloads).noSpace = true;
    expect(await log.retry(e), RetryResult.failed);
    await pumpEventQueue(times: 100);
    expect(c.read(activityLogProvider).attention, hasLength(1));
    expect(log.retryAvailability(e).enabled, isTrue);
  });

  test('killed before the download ran: the line can be retried again at the next start', () async {
    await row(failed);
    var c = container();
    var (log, e) = await loaded(c);
    expect(await log.retry(e), RetryResult.queued);
    await pumpEventQueue(times: 100);
    c.dispose(); // the download queue is in memory only
    c = container();
    (log, e) = await loaded(c);
    expect(c.read(activityLogProvider).attentionCount, 1);
    expect(log.retryAvailability(e).block, null);
  });

  test('once the retried download wrote its own line, the old one stays retried after a restart', () async {
    await row(failed);
    var c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      downloadsProvider.overrideWith(_Downloads.new),
      downloadIndexProvider.overrideWith((ref) => Completer<Never>().future),
      logYoutubeProvider.overrideWithValue(true),
      activityProvider.overrideWith((ref) => ref.watch(_activity)),
    ]);
    addTearDown(c.dispose);
    c.listen(activityLogProvider, (_, _) {});
    final (log, e) = await loaded(c);
    await log.retry(e);
    c.read(_activity.notifier).set(const ActivityState([], [
      ActivityItem(kind: ActivityKind.download, key: 'dl-7', name: 'Uno', running: false, ref: DownloadRef(7)),
    ]));
    await pumpEventQueue(times: 100);
    c.dispose();
    c = container();
    await pumpEventQueue(times: 100);
    final old = c.read(activityLogProvider).entries.singleWhere((x) => x.id == e.id);
    expect((old.detail!['retried'], old.detail!['pending']), (true, null));
    expect(c.read(activityLogProvider).attention, isEmpty);
  });

  for (final song in [true, false]) {
    test('a «Riprova» of ${song ? 'a song' : 'an episode'} then cancelled: no line, retriable at once', () async {
      var episode = 0;
      if (!song) {
        final pod = await db.into(db.podcasts).insert(PodcastsCompanion.insert(feedUrl: 'http://f', title: 'P', addedAt: 1));
        episode = await db.into(db.podcastEpisodes).insert(
            PodcastEpisodesCompanion.insert(podcastId: pod, guid: 'g', title: 'Puntata', audioUrl: 'u'));
      }
      await row(song ? failed : {'kindOf': 'podcast', 'episodeId': episode, 'reason': 'offline'});
      final c = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        downloadsProvider.overrideWith(_Downloads.new),
        podcastDownloadsProvider.overrideWith(_Episodes.new),
        downloadIndexProvider.overrideWith((ref) => Completer<Never>().future),
        logYoutubeProvider.overrideWithValue(true),
        activityProvider.overrideWith((ref) => buildActivity(
            scan: const ScanState(),
            enrich: const EnrichJobState(),
            downloads: ref.watch(downloadsProvider),
            episodes: ref.watch(podcastDownloadsProvider),
            outgoing: const [])),
      ]);
      addTearDown(c.dispose);
      c.listen(activityLogProvider, (_, _) {});
      final (log, e) = await loaded(c);
      expect(await log.retry(e), RetryResult.queued);
      await pumpEventQueue(times: 100);
      expect(c.read(activityLogProvider).attention, isEmpty);

      song
          ? (c.read(downloadsProvider.notifier) as _Downloads).put(DownloadStatus.cancelled)
          : c.read(podcastDownloadsProvider.notifier).cancel(episode);
      await pumpEventQueue(times: 100);

      final s = c.read(activityLogProvider);
      expect(s.entries.map((x) => x.id), [e.id], reason: 'a cancelled download writes no line');
      expect(s.attention.map((x) => x.id), [e.id]);
      expect(s.entries.single.detail!['pending'], null);
      expect(log.retryAvailability(s.entries.single).enabled, isTrue);
      expect(log.retryAvailability(e).enabled, isTrue);
    });
  }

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

  test('an episode goes back to the podcast queue, also in a build without YouTube', () async {
    final pod = await db.into(db.podcasts).insert(PodcastsCompanion.insert(feedUrl: 'http://f', title: 'P', addedAt: 1));
    final id = await db.into(db.podcastEpisodes).insert(
        PodcastEpisodesCompanion.insert(podcastId: pod, guid: 'g', title: 'Puntata', audioUrl: 'u'));
    await row({'kindOf': 'podcast', 'episodeId': id, 'reason': 'offline'}, name: 'Puntata');
    final c = container(youtube: false);
    final (log, e) = await loaded(c);
    expect(await log.retry(e), RetryResult.queued);
    expect((c.read(podcastDownloadsProvider.notifier) as _Episodes).added, [(id, 'Puntata')]);
  });

  test('an episode that is gone says so and stays in «Da guardare»', () async {
    await row({'kindOf': 'podcast', 'episodeId': 9, 'reason': 'offline'}, name: 'Puntata');
    final c = container();
    final (log, e) = await loaded(c);
    expect(await log.retry(e), RetryResult.gone);
    await pumpEventQueue(times: 100);
    expect((c.read(podcastDownloadsProvider.notifier) as _Episodes).added, isEmpty);
    expect(c.read(activityLogProvider).attention, hasLength(1));
  });

  test('a song already on the device says so', () async {
    await row(failed);
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      downloadsProvider.overrideWith(_Downloads.new),
      downloadIndexProvider.overrideWith((ref) async => _Index()),
      logYoutubeProvider.overrideWithValue(true),
      activityProvider.overrideWithValue(const ActivityState([], [])),
    ]);
    addTearDown(c.dispose);
    c.listen(activityLogProvider, (_, _) {});
    c.listen(downloadIndexProvider, (_, _) {});
    final (log, e) = await loaded(c);
    (c.read(downloadsProvider.notifier) as _Downloads).noSpace = true; // nothing to queue
    expect(await log.retry(e), RetryResult.alreadyThere);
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
