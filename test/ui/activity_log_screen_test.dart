import 'package:codecore/data/settings/app_settings.dart' show AppSettings;
import 'package:codecore/providers/settings_providers.dart' show SettingsNotifier, settingsProvider;
import 'package:codecore/data/repositories/import_repository.dart' show ImportStatus;
import 'package:codecore/core/text/song_key.dart' show mixDiffers;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/activity_log_providers.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/providers/recognition_providers.dart';
import 'package:codecore/data/repositories/track_identity.dart';
import 'package:codecore/services/import/playlist_import_service.dart';
import 'package:codecore/l10n/app_localizations_it.dart';
import 'package:codecore/ui/screens/activity/activity_log_entry.dart' show logDayLabel;
import 'package:codecore/ui/screens/activity/activity_log_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

class _Svc extends Fake implements PlaylistImportService {
  int paused = 0, cancelled = 0;
  bool failing = false;
  @override
  Future<void> pauseAll() async {
    paused++;
    if (failing) throw StateError('db busy');
  }
  @override
  Future<void> cancelAll() async => cancelled++;
}

class _Blur extends SettingsNotifier {
  _Blur(this.blurred);
  final bool blurred;
  @override
  AppSettings build() => AppSettings(blurredChrome: blurred);
}

class _Log extends ActivityLogNotifier {
  _Log(this.entries, [this.attention = const []]);
  final List<LogEntry> entries;
  final List<LogEntry> attention;
  static int cleared = 0;

  @override
  ActivityLogState build() => ActivityLogState(entries, entries.length, null, attention);
  void push(LogEntry e) => state = ActivityLogState([e, ...state.entries], state.total + 1);

  @override
  Future<void> prune() async {}
  @override
  Future<void> clear() async {
    cleared++;
    state = const ActivityLogState([], 0);
  }
}

/// Only the first [first] lines are loaded; loadMore adds the rest.
class _Paged extends _Log {
  _Paged(super.entries, this.first);
  final int first;
  int loads = 0;

  @override
  ActivityLogState build() => ActivityLogState(entries.take(first).toList(), entries.length, logCounts(entries));
  @override
  Future<void> loadMore() async {
    loads++;
    state = ActivityLogState(entries, entries.length, logCounts(entries));
  }
}

final _proposal = (
  track: Track(hiddenByFolder: false, excludeFromStats: false, saved: false, 
    coverSource: 0, id: 1, path: '/m/1.mp3', title: 'Uno', artist: 'A', albumKey: 'k', durationMs: 1000,
    format: 'mp3', sizeBytes: 1, mtimeMs: 1, hasCover: false, isFavorite: false, enrichStatus: 0,
    userEdited: false, missing: false, ignored: false, kind: 0, addedAt: 1, playCount: 0,
  ),
  rec: const Recognition(
    at: 1, src: RecogSource.tags, sure: true, identity: TrackIdentity(title: 'Uno', artist: 'A'), prop: 'open'),
);

LogEntry _dl(DateTime at, String name, {int? id}) => LogEntry(
  id: id,
  at: at,
  item: ActivityItem(kind: ActivityKind.download, key: 'k$name', name: name, running: false),
);

final _imp = PlaylistImport(
  id: 1, playlistId: 1, sourceName: 'S', status: ImportStatus.running.index, createdAt: 0,
  sourceKind: 'exportify', folderPath: null, numberFiles: false, linkOnly: false, planFirst: false, fetchCovers: false,
);

void main() {
  final now = DateTime.now();
  final noon = DateTime(now.year, now.month, now.day, 12);
  final old = noon.subtract(const Duration(days: 5));
  final entries = [
    _dl(noon, 'Volare', id: 1),
    LogEntry(id: 2, at: noon.subtract(const Duration(minutes: 5)), importName: 'Spotify', event: ImportEventKind.toolMissing),
    _dl(noon.subtract(const Duration(minutes: 10)), 'Blue Monday', id: 3),
    LogEntry(
      id: 4,
      at: noon.subtract(const Duration(days: 1)),
      item: const ActivityItem(kind: ActivityKind.scan, key: 's', name: null, done: 340, total: 340, running: false),
    ),
    LogEntry(
      id: 5,
      at: old,
      correction: ActivityLogRow(id: 1, at: 0, kind: 'correction', name: 'n', done: 0, total: 0, failed: 0),
      detail: const {
        'old': {'title': 'Vecchio', 'artist': 'Chan'},
        'new': {'title': 'Nuovo', 'artist': 'Band'},
      },
    ),
  ];

  final radio = LogEntry(
    id: 6,
    at: noon.subtract(const Duration(days: 2)),
    item: const ActivityItem(kind: ActivityKind.radio, key: 'r', name: null, running: false),
  );

  Future<void> tapFilter(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pump();
  }

  Future<void> pump(WidgetTester tester, {double scale = 1, bool backdrop = false, bool blurred = false, List<LogEntry>? only, Size size = const Size(400, 900), bool proposals = false, bool mix = false, int? firstPage, bool importing = false, bool paused = false, _Svc? svc, List<LogEntry> attention = const []}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    _Log.cleared = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(() => _Blur(blurred)),
          activityLogProvider.overrideWith(() => firstPage == null ? _Log(only ?? entries, attention) : _Paged(only ?? entries, firstPage)),
          unfinishedImportsProvider.overrideWith((ref) => Stream.value([if (importing) paused ? _imp.copyWith(status: ImportStatus.paused.index) : _imp])),
          if (svc != null) playlistImportServiceProvider.overrideWithValue(svc),
          proposalsProvider.overrideWith((ref) => Stream.value(proposals ? [mix ? (track: _proposal.track, rec: const Recognition(at: 1, src: RecogSource.tags, sure: true, identity: TrackIdentity(title: 'Uno (Remix)', artist: 'A'), prop: 'open')) : _proposal] : const [])),
        ],
        child: MaterialApp(
          theme: ThemeData(scaffoldBackgroundColor: backdrop ? Colors.transparent : null),
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
            child: w!,
          ),
          home: const ActivityLogScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('a backup with no folder says it in the app language', (tester) async {
    await pump(tester, only: [
      LogEntry(
        id: 9,
        at: noon,
        item: const ActivityItem(kind: ActivityKind.backup, key: 'b', name: null, running: false, failed: true),
        detail: const {'error': "FileSystemException: no writable backup folder, path = ''"},
      ),
    ]);
    expect(find.textContaining('Scegli dove salvarlo'), findsOneWidget);
    expect(find.textContaining('FileSystemException'), findsNothing);
  });

  testWidgets('Ferma tutto and Annulla tutto are hidden without imports', (tester) async {
    await pump(tester);
    expect(find.text('Ferma tutto'), findsNothing);
    expect(find.text('Annulla tutto'), findsNothing);
  });

  testWidgets('Ferma tutto is hidden when nothing runs', (tester) async {
    await pump(tester, importing: true, paused: true, svc: _Svc());
    expect(find.text('Ferma tutto'), findsNothing);
    expect(find.text('Annulla tutto'), findsOneWidget);
  });

  testWidgets('a failing bulk action is shown, not thrown', (tester) async {
    final svc = _Svc()..failing = true;
    await pump(tester, importing: true, svc: svc);
    await tester.tap(find.text('Ferma tutto'));
    await tester.pump();
    expect(svc.paused, 1);
    expect(find.textContaining('non riuscita su alcune importazioni'), findsOneWidget);
  });

  testWidgets('Ferma tutto and Annulla tutto act on all imports, the second after asking', (tester) async {
    final svc = _Svc();
    await pump(tester, importing: true, svc: svc);
    await tester.tap(find.text('Ferma tutto'));
    expect(svc.paused, 1);
    await tester.tap(find.text('Annulla tutto'));
    await tester.pumpAndSettle();
    expect(svc.cancelled, 0, reason: 'asks first');
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Annulla tutto')));
    await tester.pumpAndSettle();
    expect(svc.cancelled, 1);
  });

  testWidgets('lines are grouped under Oggi, Ieri and the date', (tester) async {
    await pump(tester);
    expect(find.text('Oggi'), findsOneWidget);
    expect(find.text('Ieri'), findsOneWidget);
    expect(find.text(DateFormat.MMMEd('it').format(DateTime(old.year, old.month, old.day))), findsOneWidget);
  });

  for (final (backdrop, blurred) in [(false, false), (true, false), (true, true)]) {
    testWidgets('the pinned day header with backdrop=$backdrop blurredChrome=$blurred', (tester) async {
      await pump(tester, backdrop: backdrop, blurred: blurred);
      final header = find.byType(PinnedHeaderSliver).first;
      final box = find.descendant(of: header, matching: find.byType(ColoredBox));
      final blur = find.descendant(of: header, matching: find.byType(BackdropFilter));
      expect(box, backdrop && blurred ? findsNothing : findsOneWidget);
      expect(blur, backdrop && blurred ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('the area filters keep only their lines', (tester) async {
    await pump(tester, only: [...entries, radio]);
    await tapFilter(tester, 'Online');
    expect(find.text('Radio controllate'), findsOneWidget);
    expect(find.text('Libreria aggiornata'), findsNothing);
    expect(find.text('Oggi'), findsNothing);
    await tapFilter(tester, 'Sistema');
    expect(find.text('Nessuna voce con questo filtro.'), findsOneWidget);
  });

  testWidgets('«Da guardare» comes first and its line is not repeated in its day', (tester) async {
    await pump(tester, only: entries, attention: [entries[1]]);
    expect(find.text('Da guardare'), findsOneWidget);
    expect(find.text('Manca il componente per scaricare da YouTube.'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Da guardare')).dy, lessThan(tester.getTopLeft(find.text('Oggi')).dy));
  });

  testWidgets('a failure says «Non riuscito» and «Come risolvere» gives the steps', (tester) async {
    await pump(tester);
    expect(find.text('Non riuscito'), findsOneWidget);
    expect(find.text('Manca il componente per scaricare da YouTube.'), findsOneWidget);
    await tester.tap(find.text('Come risolvere'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('1. '), findsOneWidget);
    expect(find.textContaining('Riprendi'), findsOneWidget);
  });

  testWidgets('desktop: «Come risolvere» opens the guide even on the row already picked', (tester) async {
    await pump(tester, size: const Size(1200, 800));
    // From 155 on, wide desktop opens sheets as a centred dialog.
    expect(find.byType(Dialog), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'Come risolvere'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(Dialog), findsOneWidget);
  });

  testWidgets('«Svuota registro» asks first; Annulla keeps the lines', (tester) async {
    await pump(tester);
    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Svuota registro'));
    await tester.pumpAndSettle();
    expect(find.text('Svuotare il registro?'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(_Log.cleared, 0);
    expect(find.text('Oggi'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Svuota registro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Svuota'));
    await tester.pumpAndSettle();
    expect(_Log.cleared, 1);
  });

  testWidgets('the downloads of a day are one row that opens on the songs', (tester) async {
    await pump(tester);
    expect(find.text('2 brani scaricati'), findsOneWidget);
    expect(find.text('Volare'), findsNothing);
    await tester.tap(find.text('Mostra i brani'));
    await tester.pump();
    expect(find.text('Volare'), findsOneWidget);
    expect(find.text('Blue Monday'), findsOneWidget);
  });

  testWidgets('a correction shows old and new on two lines, with Ripristina', (tester) async {
    await pump(tester);
    expect(find.text('Vecchio – Chan'), findsOneWidget);
    expect(find.text('Nuovo – Band'), findsOneWidget);
    expect(find.text('Ripristina'), findsOneWidget);
  });

  testWidgets('no overflow at text scale 2.0 on a phone', (tester) async {
    await pump(tester, scale: 2);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  LogEntry fileFail(String why) => LogEntry(
    at: noon,
    correction: ActivityLogRow(
      id: 2, at: 0, kind: 'correction', name: 'Volare', done: 0, total: 0, failed: 1, detail: '{"trackId":1,"file":"$why"}'),
    detail: {'trackId': 1, 'file': why},
  );

  testWidgets('a failed tag write names the song and the step for its reason; no Ripristina', (tester) async {
    await pump(tester, only: [fileFail('readOnly')]);
    expect(find.text('Correzione salvata, file non aggiornato'), findsOneWidget);
    expect(find.text('Volare'), findsOneWidget);
    expect(find.text('Non riuscito'), findsOneWidget);
    expect(find.text('Ripristina'), findsNothing);
    await tester.tap(find.text('Come risolvere'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Rimuovi la sola lettura'), findsOneWidget);
    expect(find.text('file in sola lettura'), findsOneWidget, reason: 'the technical line is the reason, not the enum name');
  });

  testWidgets('a format that cannot be written has no steps to offer', (tester) async {
    await pump(tester, only: [fileFail('unsupported')]);
    expect(find.text('Come risolvere'), findsNothing);
  });

  testWidgets('the label of a correction says from and to', (tester) async {
    final sem = tester.ensureSemantics();
    await pump(tester);
    expect(find.bySemanticsLabel(RegExp('Da Vecchio – Chan a Nuovo – Band')), findsOneWidget);
    sem.dispose();
  });

  testWidgets('desktop: the list and the line picked side by side; the first one is shown at the start', (tester) async {
    await pump(tester, size: const Size(1200, 800), only: [...entries, radio]);
    expect(find.text('2 brani scaricati'), findsNWidgets(2), reason: 'first row, in the list and in the panel');
    await tester.tap(find.text('Libreria aggiornata'));
    await tester.pump();
    expect(find.text('Libreria aggiornata'), findsNWidgets(2), reason: 'in the list and in the panel');
    expect(find.text('2 brani scaricati'), findsOneWidget);
    await tapFilter(tester, 'Online');
    expect(find.text('Radio controllate'), findsNWidgets(2), reason: 'the pick is gone: the first line is shown');
  });

  testWidgets('desktop: the panel of a group of downloads lists every song of the group', (tester) async {
    await pump(tester, size: const Size(1200, 800));
    expect(find.text('Volare'), findsOneWidget);
    expect(find.text('Blue Monday'), findsOneWidget);
  });

  testWidgets('a group of downloads stays open when another download arrives', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Mostra i brani'));
    await tester.pump();
    final log = ProviderScope.containerOf(tester.element(find.byType(ActivityLogScreen))).read(activityLogProvider.notifier) as _Log;
    log.push(_dl(noon.add(const Duration(minutes: 1)), 'Nuova'));
    await tester.pump();
    expect(find.text('3 brani scaricati'), findsOneWidget);
    expect(find.text('Volare'), findsOneWidget);
    expect(find.text('Nascondi i brani'), findsOneWidget);
  });

  testWidgets('«Da confermare» card spells «→ new» and warns when the mix differs', (tester) async {
    await pump(tester, proposals: true);
    expect(find.text('→ Uno – A'), findsOneWidget);
    expect(find.textContaining('Mix o versione diversa'), findsNothing);
  });

  testWidgets('«Da confermare» card warns when the proposed mix differs', (tester) async {
    await pump(tester, proposals: true, mix: true);
    expect(find.text('→ Uno (Remix) – A'), findsOneWidget);
    expect(find.textContaining('Mix o versione diversa'), findsOneWidget);
    expect(mixDiffers('Imagine - Remastered 2010', 'Imagine (Ultimate Mix)'), isTrue);
    expect(mixDiffers('Imagine - Remastered 2010', 'Imagine'), isFalse);
    expect(mixDiffers('Song (Live)', 'Song (Live at X)'), isFalse);
    expect(mixDiffers('Song', 'Song (Remix)'), isTrue);
  });

  testWidgets('«Da confermare» shows with Tutto and Brani only', (tester) async {
    await pump(tester, proposals: true);
    expect(find.byKey(const ValueKey('to-confirm')), findsOneWidget);
    await tapFilter(tester, 'Online');
    expect(find.byKey(const ValueKey('to-confirm')), findsNothing);
    await tapFilter(tester, 'Brani');
    expect(find.byKey(const ValueKey('to-confirm')), findsOneWidget);
  });

  testWidgets('a filter with nothing on the first page reads on until it finds lines', (tester) async {
    // 50 downloads fill the first page; the only online line is further down.
    final many = [for (var i = 0; i < 50; i++) _dl(noon.subtract(Duration(minutes: i)), 'D$i'), radio];
    await pump(tester, only: many, firstPage: 50);
    await tapFilter(tester, 'Online');
    await tester.pump();
    await tester.pump();
    final log = ProviderScope.containerOf(tester.element(find.byType(ActivityLogScreen))).read(activityLogProvider.notifier) as _Paged;
    expect(log.loads, greaterThan(0));
    expect(find.text('Radio controllate'), findsOneWidget);
  });

  testWidgets('a filter that has no line at all does not read the pages', (tester) async {
    final many = [for (var i = 0; i < 50; i++) _dl(noon.subtract(Duration(minutes: i)), 'D$i'), entries.last];
    await pump(tester, only: many, firstPage: 50);
    final log = ProviderScope.containerOf(tester.element(find.byType(ActivityLogScreen))).read(activityLogProvider.notifier) as _Paged;
    final before = log.loads; // the end of the list asks for more while the filter is Tutto
    await tapFilter(tester, 'Sistema');
    await tester.pump();
    await tester.pump();
    expect(log.loads, before);
  });

  test('«Ieri» also on the first of January', () {
    final l = AppLocalizationsIt();
    final now = DateTime(2026, 1, 1, 10);
    expect(logDayLabel(l, 'it', DateTime(2025, 12, 31), now), 'Ieri');
    expect(logDayLabel(l, 'it', DateTime(2026, 1, 1), now), 'Oggi');
  });
}
