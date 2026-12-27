// The states of the Registro and the details of a line (269.8, 269.10).
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/activity_log_providers.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/download_log_detail.dart';
import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:codecore/providers/recognition_providers.dart';
import 'package:codecore/providers/second_opinion_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/data/settings/app_settings.dart';
import 'package:codecore/services/online/enrich/second_opinion.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/ui/screens/activity/activity_log_screen.dart';
import 'package:codecore/ui/screens/library/second_opinion_log_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings();
}

class _Downloads extends DownloadsNotifier {
  @override
  List<DownloadItem> build() => const [];
}

class _Episodes extends PodcastDownloadsNotifier {
  @override
  List<EpisodeDownload> build() => const [];
}

class _Log extends ActivityLogNotifier {
  _Log(this.initial);
  final ActivityLogState initial;
  int reloads = 0;
  @override
  ActivityLogState build() => initial;
  @override
  Future<void> prune() async {}
  @override
  Future<void> reload() async => reloads++;
  @override
  Future<void> loadMore() async {}
}

class _Job extends SecondOpinionNotifier {
  _Job(this.lines);
  final List<SecondOpinionLine> lines;
  @override
  SecondOpinionState build() => SecondOpinionState(log: lines);
}

final _now = DateTime.now();
final _noon = DateTime(_now.year, _now.month, _now.day, 12);

const _result = YtResult(id: 'abc', title: 'Uno', channel: 'C', duration: null);

LogEntry _download({int id = 1, Map<String, Object?>? detail, bool failed = true, String name = 'Uno'}) => LogEntry(
      id: id,
      at: _noon,
      detail: detail,
      item: ActivityItem(kind: ActivityKind.download, key: 'k$id', name: name, running: false, failed: failed),
    );

final _network = downloadDetail(
    const DownloadItem(id: 1, result: _result, status: DownloadStatus.failed, error: YtErrorKind.network));

ActivityLogState _state(List<LogEntry> entries, {int? total, List<LogEntry> attention = const []}) =>
    ActivityLogState(entries, total ?? entries.length, null, attention);

void main() {
  Future<_Log> pump(
    WidgetTester tester,
    ActivityLogState state, {
    double scale = 1,
    String lang = 'it',
    Size size = const Size(400, 900),
    List<SecondOpinionLine> opinion = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final log = _Log(state);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsProvider.overrideWith(_Settings.new),
        activityLogProvider.overrideWith(() => log),
        downloadsProvider.overrideWith(_Downloads.new),
        podcastDownloadsProvider.overrideWith(_Episodes.new),
        secondOpinionJobProvider.overrideWith(() => _Job(opinion)),
        unfinishedImportsProvider.overrideWith((ref) => Stream.value(const [])),
        proposalsProvider.overrideWith((ref) => Stream.value(const [])),
      ],
      child: MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: w!),
        home: const ActivityLogScreen(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    return log;
  }

  bool trashOff(WidgetTester tester) =>
      tester.widget<IconButton>(find.byKey(const ValueKey('log-clear'))).onPressed == null;

  testWidgets('first load: a skeleton, not «empty»', (tester) async {
    await pump(tester, const ActivityLogState.loading());
    expect(find.text('Ancora niente da mostrare'), findsNothing);
    expect(trashOff(tester), isTrue);
  });

  testWidgets('empty: says what will show up; «Svuota» is off', (tester) async {
    await pump(tester, _state(const []));
    expect(find.text('Ancora niente da mostrare'), findsOneWidget);
    expect(find.textContaining('per 30 giorni'), findsOneWidget);
    expect(trashOff(tester), isTrue);
  });

  testWidgets('a failed read offers «Riprova»', (tester) async {
    final log = await pump(tester, const ActivityLogState.loading().copyWith(loaded: true, error: StateError('x')));
    expect(find.text('Non riesco a leggere il Registro'), findsOneWidget);
    await tester.tap(find.text('Riprova'));
    expect(log.reloads, 1);
  });

  testWidgets('more lines on the way, and only finished things: no «Da guardare»', (tester) async {
    await pump(tester, ActivityLogState([_download(failed: false)], 90, const {LogArea.all: 90}));
    expect(find.text('Da guardare'), findsNothing);
    expect(find.text('Carico altre voci…'), findsOneWidget);
  });

  testWidgets('an area with nothing offers to show all; section titles are headers', (tester) async {
    final sem = tester.ensureSemantics();
    await pump(tester, _state([_download(failed: false)]));
    expect(tester.getSemantics(find.text('Oggi')).flagsCollection.isHeader, isTrue);
    await tester.tap(find.text('Online'));
    await tester.pump();
    expect(find.text('Niente in «Online»'), findsOneWidget);
    await tester.tap(find.text('Mostra tutto'));
    await tester.pump();
    expect(find.text('Uno'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Fatto\. Uno\. Brano scaricato\. 12:00$')), findsOneWidget);
    sem.dispose();
  });

  testWidgets('a line of a newer app is shown as such', (tester) async {
    await pump(tester, _state([
      LogEntry(id: 1, at: _noon, storedKind: 'hologram', item: const ActivityItem(
          kind: ActivityKind.scan, key: 'x', name: null, running: false)),
    ]));
    expect(find.text('Attività sconosciuta'), findsOneWidget);
  });

  testWidgets('a failed download: cause, «Riprova» in the row and in its page', (tester) async {
    final e = _download(detail: _network);
    await pump(tester, _state([e], attention: [e]));
    expect(find.text('Non riuscito'), findsOneWidget);
    expect(find.text('Riprova'), findsOneWidget);
    await tester.tap(find.text('Uno'));
    await tester.pumpAndSettle();
    expect(find.text('Download non riuscito'), findsOneWidget);
    expect(find.text('Cosa è successo'), findsOneWidget);
    expect(find.text('Come risolvere'), findsOneWidget);
    expect(find.text('network'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(find.byKey(const ValueKey('log-retry-1'))).onPressed, isNotNull);
  });

  testWidgets('an old line has no «Riprova»: it says why and offers the search', (tester) async {
    await pump(tester, _state([_download()]));
    expect(find.text('Riprova'), findsNothing);
    expect(find.text('causa non registrata'), findsOneWidget);
    await tester.tap(find.text('Uno'));
    await tester.pumpAndSettle();
    expect(find.text('Cerca il brano'), findsOneWidget);
    expect(find.textContaining('versione vecchia: cerca'), findsOneWidget);
  });

  testWidgets('second opinion: the outcome in the detail, then «Vedi i brani»', (tester) async {
    final entry = LogEntry(
      id: 3,
      at: _noon,
      item: const ActivityItem(kind: ActivityKind.secondOpinion, key: 's', name: null, done: 2, total: 2, running: false),
    );
    final lines = [
      SecondOpinionLine(trackId: 1, title: 'Sì', artist: 'A', at: _noon, kind: SecondOpinionKind.confirmed),
      SecondOpinionLine(trackId: 2, title: 'No', artist: 'B', at: _noon, kind: SecondOpinionKind.notConfirmed),
    ];
    await pump(tester, _state([entry]), opinion: lines);
    await tester.tap(find.text('Secondo parere da YouTube Music'));
    await tester.pumpAndSettle();
    expect(find.text('1 confermati, 1 da rivedere'), findsOneWidget);
    expect(find.text('No'), findsOneWidget);
    await tester.tap(find.text('Vedi i brani'));
    await tester.pumpAndSettle();
    expect(find.byType(SecondOpinionLogScreen), findsOneWidget);
  });

  testWidgets('second opinion of an earlier session: only the summary is left', (tester) async {
    final entry = LogEntry(
      id: 3,
      at: _noon,
      item: const ActivityItem(kind: ActivityKind.secondOpinion, key: 's', name: null, done: 2, total: 2, running: false),
    );
    await pump(tester, _state([entry]), size: const Size(1200, 800));
    expect(find.textContaining('L’elenco non c’è più'), findsOneWidget);
  });

  for (final lang in ['de', 'pt', 'fr']) {
    for (final size in const [Size(360, 800), Size(1000, 700)]) {
      testWidgets('200% in $lang at ${size.width}: list and detail without overflow', (tester) async {
        final e = _download(detail: _network, name: 'Luce (Tramonti a nord est)');
        await pump(tester, _state([e, _download(id: 2, failed: false)], total: 80, attention: [e]),
            scale: 2, lang: lang, size: size);
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
        await tester.pump(const Duration(milliseconds: 100));
        if (size.width < 840) {
          await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
          await tester.pump(const Duration(milliseconds: 100));
          await tester.tap(find.text('Luce (Tramonti a nord est)'));
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump(const Duration(milliseconds: 400));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
