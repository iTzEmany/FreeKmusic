// What the Registro writes and says for a failed download (269.3).
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/activity_log_providers.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/download_log_detail.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/ui/screens/activity/activity_log_entry.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Locale;

const _result = YtResult(id: 'abc', title: 'Uno', channel: 'C', duration: null);

class _Downloads extends DownloadsNotifier {
  @override
  List<DownloadItem> build() => const [
    DownloadItem(id: 1, result: _result, status: DownloadStatus.failed, error: YtErrorKind.network),
    DownloadItem(id: 2, result: _result, status: DownloadStatus.done),
  ];
}

class _Episodes extends PodcastDownloadsNotifier {
  @override
  List<EpisodeDownload> build() => const [
    EpisodeDownload(episodeId: 9, title: 'E', status: EpisodeDownloadStatus.failed, error: PodcastErrorKind.offline),
  ];
}

class _Activity extends Notifier<ActivityState> {
  @override
  ActivityState build() => const ActivityState([], []);
  void set(ActivityState s) => state = s;
}

final _activity = NotifierProvider<_Activity, ActivityState>(_Activity.new);

void main() {
  final l = lookupAppLocalizations(const Locale('it'));

  test('a failed download and episode keep the cause; a finished one writes nothing more', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      downloadsProvider.overrideWith(_Downloads.new),
      podcastDownloadsProvider.overrideWith(_Episodes.new),
      activityProvider.overrideWith((ref) => ref.watch(_activity)),
    ]);
    addTearDown(c.dispose);
    c.listen(activityLogProvider, (_, _) {});
    ActivityItem item(String key, String name, ActivityRef ref, {bool failed = true}) =>
        ActivityItem(kind: ActivityKind.download, key: key, name: name, running: false, failed: failed, ref: ref);
    c.read(_activity.notifier).set(ActivityState(const [], [
      item('dl-1', 'Uno', const DownloadRef(1)),
      item('dl-2', 'Due', const DownloadRef(2), failed: false),
      item('pod-9-1', 'E', const PodcastDownloadRef(9)),
    ]));
    await pumpEventQueue();

    final by = {for (final e in c.read(activityLogProvider).entries) e.item!.name: e};
    expect(by['Due']!.detail, isNull);
    expect(ytResultFromDetail(by['Uno']!.detail)!.id, 'abc');
    expect(by['E']!.detail!['episodeId'], 9);

    final uno = logText(l, by['Uno']!);
    expect((uno.detail, uno.cause, uno.outcome), ('Uno', l.ytErrNetwork, LogOutcome.failed));
    expect(uno.how, [l.logHowOnline]);
    expect(logText(l, by['E']!).cause, l.podcastErrOffline);
  });

  test('a row without a cause says so, without guessing', () {
    final old = logText(l, LogEntry.fromRow(const ActivityLogRow(
        id: 1, at: 0, kind: 'download', name: 'Uno', done: 0, total: 0, failed: 1)));
    expect((old.cause, old.why), ('causa non registrata', l.logNoCause));
    expect(old.how, isEmpty);
  });
}
