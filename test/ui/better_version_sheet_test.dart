import 'dart:async';
import 'dart:io';
import 'dart:ui' show SemanticsAction;

import 'package:codecore/data/db/app_database.dart' show Track;
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/better_version_providers.dart';
import 'package:codecore/providers/library_check_providers.dart';
import 'package:codecore/providers/preview_providers.dart';
import 'package:codecore/services/audio/preview_player.dart' show PreviewState;
import 'package:codecore/services/library/app_trash.dart';
import 'package:codecore/services/library/better_version.dart';
import 'package:codecore/ui/screens/library/app_trash_tile.dart';
import 'package:codecore/ui/screens/library/better_version_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

const _track = Track(hiddenByFolder: false,
  saved: false, coverSource: 0, id: 7, path: '/m/a.mp3', title: 'Sale e Vento', artist: 'Lena', album: null, albumKey: 'k',
  durationMs: 192000, format: 'mp3', sizeBytes: 1, mtimeMs: 1, hasCover: false, isFavorite: false, enrichStatus: 0,
  userEdited: false, missing: false, ignored: false, kind: 0, addedAt: 1, playCount: 0, bitrateKbps: 96,
);

class _FakeService implements BetterVersionService {
  _FakeService(this.found);
  final Completer<BetterVersionCandidate?> found;
  final discarded = <String>[];
  var replaced = 0;
  ReplaceResult result = const ReplaceResult.ok();

  @override
  Future<BetterVersionCandidate?> search(Track t, {cancel, onProgress}) => found.future;
  @override
  Future<void> discard(BetterVersionCandidate c) async {
    discarded.add(c.tempPath);
    final f = File(c.tempPath);
    if (f.existsSync()) f.deleteSync();
  }

  @override
  Future<ReplaceResult> replace(BetterVersionCandidate c) async {
    replaced++;
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeTrash implements AppTrash {
  _FakeTrash(this.entries);
  final List<AppTrashEntry> entries;
  final restored = <AppTrashEntry>[];
  @override
  Future<List<AppTrashEntry>> list() async => entries;
  @override
  Future<ReplaceResult> restore(AppTrashEntry e) async {
    restored.add(e);
    return const ReplaceResult.ok();
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// A preview that only records who plays (the real one needs the audio handler).
class _FakePreview extends PreviewNotifier {
  @override
  PreviewState build() => const PreviewState();
  @override
  Future<void> start(Track track) async => state = PreviewState(trackId: track.id);
  @override
  Future<void> stop() async {
    await null; // like the real one: the state follows asynchronously, never inside dispose
    if (ref.mounted) state = const PreviewState();
  }
}

Widget _app(List<Override> o, Widget home) => ProviderScope(
  overrides: [previewProvider.overrideWith(_FakePreview.new), ...o],
  child: MaterialApp(
    locale: const Locale('it'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: home),
  ),
);

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('better_sheet'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<_FakeService> open(WidgetTester tester, {bool truncated = true, List<Override> extra = const []}) async {
    final svc = _FakeService(Completer());
    final temp = File('${dir.path}/new.opus')..writeAsStringSync('x');
    await tester.pumpWidget(
      _app(
        [betterVersionServiceProvider.overrideWithValue(svc), ...extra],
        Builder(builder: (c) => TextButton(onPressed: () => showBetterVersionSheet(c, _track), child: const Text('go'))),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    svc.found.complete(
      BetterVersionCandidate(
        track: _track,
        tempPath: temp.path,
        truncated: truncated,
        kbps: 256,
        durationMs: 221000,
        format: 'opus',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return svc;
  }

  FilledButton replaceBtn(WidgetTester tester) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Sostituisci'));

  testWidgets('searching state with Annulla, then old and new values; Sostituisci only after a listen', (tester) async {
    final svc = _FakeService(Completer());
    await tester.pumpWidget(
      _app(
        [betterVersionServiceProvider.overrideWithValue(svc)],
        Builder(builder: (c) => TextButton(onPressed: () => showBetterVersionSheet(c, _track), child: const Text('go'))),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Cerco online…'), findsOneWidget);
    expect(find.text('Annulla'), findsOneWidget);
    expect(find.text('Sostituisci'), findsNothing);
    await tester.tap(find.text('Annulla'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Cerco online…'), findsNothing);

    final svc2 = await open(tester);
    expect(find.text('96 kbps'), findsOneWidget);
    expect(find.text('256 kbps'), findsOneWidget);
    expect(find.text('3:12'), findsWidgets);
    expect(find.text('3:41'), findsWidgets);
    expect(find.text('mp3'), findsOneWidget);
    expect(find.text('opus'), findsOneWidget);
    expect(find.textContaining('è troncato'), findsOneWidget);
    expect(replaceBtn(tester).onPressed, isNull, reason: 'no preview yet');
    await tester.tap(find.byTooltip('Ascolta il file attuale'));
    await tester.pump();
    expect(replaceBtn(tester).onPressed, isNull, reason: 'the OLD file heard is not enough');

    await tester.tap(find.byTooltip('Ascolta la versione trovata'));
    await tester.pump();
    expect(replaceBtn(tester).onPressed, isNotNull);
    await tester.tap(find.text('Sostituisci'));
    await tester.pumpAndSettle();
    expect(svc2.replaced, 1);
    expect(find.text('Sostituisci'), findsNothing, reason: 'the sheet closed');
    expect(svc2.discarded, isEmpty, reason: 'a replaced file is not discarded');
  });

  testWidgets('Scarta deletes the temp file and replaces nothing', (tester) async {
    final svc = await open(tester, truncated: false);
    expect(find.textContaining('è troncato'), findsNothing);
    await tester.tap(find.text('Scarta'));
    await tester.pumpAndSettle();
    expect(svc.discarded, hasLength(1));
    expect(File(svc.discarded.single).existsSync(), isFalse);
    expect(svc.replaced, 0);
  });

  testWidgets('a good replace refreshes the check counts (a stale label or list is a bug)', (tester) async {
    var builds = 0;
    final svc = await open(
      tester,
      extra: [
        libraryCheckSummaryProvider.overrideWith((ref) async {
          builds++;
          return (total: 0, withProblem: 0);
        }),
      ],
    );
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    await c.read(libraryCheckSummaryProvider.future);
    expect(builds, 1);
    await tester.tap(find.byTooltip('Ascolta la versione trovata'));
    await tester.pump();
    await tester.tap(find.text('Sostituisci'));
    await tester.pumpAndSettle();
    expect(svc.replaced, 1);
    await c.read(libraryCheckSummaryProvider.future);
    expect(builds, 2);
  });

  testWidgets('a refused delete is shown with its cause and the sheet stays', (tester) async {
    final svc = await open(tester);
    svc.result = const ReplaceResult.error(ReplaceCause.deleteRefused);
    await tester.tap(find.byTooltip('Ascolta la versione trovata'));
    await tester.pump();
    await tester.tap(find.text('Sostituisci'));
    await tester.pumpAndSettle();
    expect(find.textContaining('rifiutato la cancellazione'), findsOneWidget);
    expect(find.text('Sostituisci'), findsOneWidget);
  });

  testWidgets('the trash tile lists entries and Ripristina calls AppTrash.restore', (tester) async {
    final entry = AppTrashEntry(
      dir: '/t/7-1',
      trackId: 7,
      title: 'Fiori di Cemento',
      deletedAt: DateTime.now().subtract(const Duration(days: 2)),
      originalPath: '/m/a.mp3',
      meta: const {},
    );
    final trash = _FakeTrash([entry]);
    await tester.pumpWidget(_app([appTrashProvider.overrideWithValue(trash)], const AppTrashTile()));
    await tester.pumpAndSettle();
    expect(find.text('1 file, restano 30 giorni'), findsOneWidget);
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    expect(find.text('Fiori di Cemento'), findsOneWidget);
    expect(find.text('Scade tra 28 giorni'), findsOneWidget);
    await tester.tap(find.text('Ripristina'));
    await tester.pumpAndSettle();
    expect(trash.restored, [entry]);
  });
  testWidgets('TalkBack: Ripristina names the file, the sheet buttons and both previews are named', (tester) async {
    final handle = tester.ensureSemantics();
    final entry = AppTrashEntry(
      dir: '/t/7-1',
      trackId: 7,
      title: 'Fiori di Cemento',
      deletedAt: DateTime.now().subtract(const Duration(days: 2)),
      originalPath: '/m/a.mp3',
      meta: const {},
    );
    await tester.pumpWidget(
      _app([
        appTrashProvider.overrideWithValue(_FakeTrash([entry])),
      ], const AppTrashTile()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    final restore = tester.getSemantics(find.bySemanticsLabel(RegExp('Ripristina Fiori di Cemento')).first);
    expect(restore.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();
  });

  testWidgets('TalkBack: sheet has named listen buttons, Sostituisci and Scarta', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    await tester.pump(const Duration(milliseconds: 500));
    for (final label in ['Ascolta il file attuale', 'Ascolta la versione trovata']) {
      final d = tester.getSemantics(find.byTooltip(label)).getSemanticsData();
      expect('${d.label} ${d.tooltip}', contains(label));
      expect(d.hasAction(SemanticsAction.tap), isTrue, reason: label);
    }
    expect(find.bySemanticsLabel('Scarta'), findsOneWidget);
    expect(find.bySemanticsLabel('Sostituisci'), findsOneWidget);
    handle.dispose();
  });
}
