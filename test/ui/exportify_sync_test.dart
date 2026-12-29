import 'dart:async';

import 'package:codecore/providers/playlist_delete_providers.dart' show playlistsProvider;
import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/services/import/exportify_zip.dart';
import 'package:codecore/services/import/import_diff.dart' show ImportDiff;
import 'package:codecore/services/import/import_options.dart';
import 'package:codecore/services/import/imported_playlist.dart';
import 'package:codecore/services/import/playlist_import_service.dart';
import 'package:codecore/ui/screens/import/exportify_sync_screen.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

ImportRow _row(int i) =>
    ImportRow(index: i, title: 'T$i', artists: const ['A']);

ImportedPlaylist _csv(String name) =>
    ImportedPlaylist(name: name, rows: [_row(0), _row(1)]);

/// Records what the screen starts; the diff is +2 for «Rock», none for «Calm».
class _FakeService implements PlaylistImportService {
  final calls = <String>[];
  bool failSync = false;
  Completer<void>? previewGate, syncGate;

  @override
  Future<ImportDiff> previewSync(ImportedPlaylist csv, int playlistId) async {
    await previewGate?.future;
    return ImportDiff(added: csv.name == 'rock' || csv.name == 'dup' ? [_row(0), _row(1)] : const []);
  }

  @override
  Future<int> sync(
    ImportedPlaylist csv,
    int playlistId, {
    ImportOptions options = const ImportOptions(),
  }) async {
    if (failSync) throw StateError('boom');
    await syncGate?.future;
    calls.add('sync ${csv.name} $playlistId');
    return 1;
  }

  @override
  Future<int> start(
    ImportedPlaylist csv, {
    String? name,
    int? intoPlaylistId,
    ImportOptions options = const ImportOptions(),
    int? blockSize,
  }) async {
    calls.add('start ${csv.name}');
    return 1;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// The screen pushed over a page, with the named playlists already there.
Future<(Harness, _FakeService)> _open(WidgetTester tester, List<String> playlists, List<String> files) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester);
  await tester.runAsync(() async {
    for (final n in playlists) {
      await h.db.customStatement("INSERT INTO playlists (name, created_at) VALUES ('$n', 1)");
    }
  });
  final svc = _FakeService();
  final zip = ExportifyZipResult([for (final f in files) (fileName: '$f.csv', playlist: _csv(f))], 0);
  await h.pump(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute<bool>(builder: (_) => ExportifySyncScreen(zip: zip))),
          child: const Text('open'),
        ),
      ),
    ),
    extraOverrides: [playlistImportServiceProvider.overrideWithValue(svc)],
  );
  await tester.tap(find.text('open'));
  await tester.pump();
  await pumpUntil(tester, () => find.byType(ListView).evaluate().isNotEmpty);
  await tester.pump(const Duration(milliseconds: 500));
  return (h, svc);
}

void main() {
  testWidgets('a chosen playlist stays listed while its preview runs', (tester) async {
    final (h, svc) = await _open(tester, ['Dup', 'dup'], ['dup', 'fresh']);
    svc.previewGate = Completer<void>();
    await tester.tap(find.widgetWithText(TextButton, 'Da scegliere'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dup').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('fresh'));
    await tester.pump();
    expect(find.text('Senza cambiamenti'), findsNothing);
    expect(tester.widget<FilledButton>(find.byWidgetPredicate((w) => w is FilledButton)).onPressed, isNull);
    svc.previewGate!.complete();
    await pumpUntil(tester, () => find.textContaining('+2 nuovi').evaluate().isNotEmpty);
    expect(find.text('Sincronizza 2 playlist'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a sync that ends under another page leaves nothing locked', (tester) async {
    final (h, svc) = await _open(tester, ['Rock'], ['rock']);
    svc.syncGate = Completer<void>();
    await tester.tap(find.text('Sincronizza 1 playlist'));
    await tester.pump();
    Navigator.of(tester.element(find.byType(ExportifySyncScreen)))
        .push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('over'))));
    await tester.pumpAndSettle();
    svc.syncGate!.complete();
    await pumpUntil(tester, () => h.store.readExportifyLastSyncAt() != null);
    await tester.pumpAndSettle();
    expect(find.text('over'), findsOneWidget, reason: 'the page on top stays');
    Navigator.of(tester.element(find.text('over'))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(ExportifySyncScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('«Seleziona tutte» leaves ambiguous entries alone', (tester) async {
    final (h, _) = await _open(tester, ['Dup', 'dup'], ['dup', 'fresh']);
    await tester.tap(find.text('Seleziona tutte'));
    await tester.pump();
    expect(find.text('Sincronizza 1 playlist'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('with nothing to choose the page says so, without a dead button', (tester) async {
    final (h, _) = await _open(tester, ['Calm'], ['calm']);
    expect(find.text('Niente da sincronizzare: 1 già aggiornata'), findsOneWidget);
    expect(find.text('Scegli le playlist'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('while the playlists load it shows a skeleton, not a spinner', (
    tester,
  ) async {
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      ExportifySyncScreen(
        zip: ExportifyZipResult([
          (fileName: 'rock.csv', playlist: _csv('rock')),
        ], 0),
      ),
      extraOverrides: [
        playlistsProvider.overrideWith((ref) => const Stream.empty()),
      ],
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(Skeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('ticks by the rules and syncs only the ticked ones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await tester.runAsync(() async {
      await h.db.customStatement(
        "INSERT INTO playlists (name, created_at) VALUES ('Rock', 1)",
      );
      await h.db.customStatement(
        "INSERT INTO playlists (name, created_at) VALUES ('Calm', 1)",
      );
      await h.db.customStatement(
        "INSERT INTO playlists (name, created_at) VALUES ('Dup', 1)",
      );
      await h.db.customStatement(
        "INSERT INTO playlists (name, created_at) VALUES ('dup', 1)",
      );
    });
    final svc = _FakeService();
    final zip = ExportifyZipResult([
      (fileName: 'rock.csv', playlist: _csv('rock')),
      (fileName: 'calm.csv', playlist: _csv('calm')),
      (fileName: 'dup.csv', playlist: _csv('dup')),
      (fileName: 'fresh.csv', playlist: _csv('fresh')),
    ], 1);
    await h.pump(
      tester,
      ExportifySyncScreen(zip: zip),
      extraOverrides: [playlistImportServiceProvider.overrideWithValue(svc)],
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.textContaining('+2 nuovi, −0 rimossi'), findsOneWidget);
    expect(find.text('Da scegliere'), findsWidgets); // dup is ambiguous
    expect(find.text('Nuova, 2 brani'), findsOneWidget); // fresh
    expect(find.text('2 brani'), findsOneWidget, reason: 'calm: unchanged, no box');
    expect(find.byType(CheckboxListTile), findsNWidgets(3));
    expect(find.text('1 playlist scelta su 3'), findsOneWidget);
    expect(find.text('Sincronizza 1 playlist'), findsOneWidget); // only rock ticked

    await tester.tap(find.text('Sincronizza 1 playlist'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    expect(svc.calls, hasLength(1));
    expect(svc.calls.single, startsWith('sync rock '));
    expect(h.store.readExportifyLastSyncAt(), isNotNull);
    await h.dispose(tester);
  });

  testWidgets('all syncs failing keeps the screen and writes no timestamp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await tester.runAsync(() async {
      await h.db.customStatement(
        "INSERT INTO playlists (name, created_at) VALUES ('Rock', 1)",
      );
    });
    final svc = _FakeService()..failSync = true;
    final zip = ExportifyZipResult([
      (fileName: 'rock.csv', playlist: _csv('rock')),
    ], 0);
    await h.pump(
      tester,
      ExportifySyncScreen(zip: zip),
      extraOverrides: [playlistImportServiceProvider.overrideWithValue(svc)],
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }

    await tester.tap(find.text('Sincronizza 1 playlist'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(h.store.readExportifyLastSyncAt(), isNull);
    expect(find.text('Sincronizzazione non riuscita. Controlla lo ZIP e riprova.'), findsOneWidget);
    expect(find.byType(ExportifySyncScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('at zero the button is there, off; «Seleziona tutte» turns it on', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      ExportifySyncScreen(
        zip: ExportifyZipResult([
          (fileName: 'fresh.csv', playlist: _csv('fresh')),
          (fileName: 'new.csv', playlist: _csv('new')),
        ], 1),
      ),
      textScale: 2,
      extraOverrides: [playlistImportServiceProvider.overrideWithValue(_FakeService())],
    );
    await pumpUntil(tester, () => find.text('Scegli le playlist').evaluate().isNotEmpty);
    expect(tester.takeException(), isNull);
    FilledButton button() => tester.widget(find.byWidgetPredicate((w) => w is FilledButton));
    expect(find.text('Scegli le playlist'), findsOneWidget);
    expect(button().onPressed, isNull);
    expect(find.text('2 playlist nuove da scegliere'), findsOneWidget);

    await tester.tap(find.text('Seleziona tutte'));
    await tester.pump();
    expect(find.text('Sincronizza 2 playlist'), findsOneWidget);
    expect(find.text('2 playlist scelte su 2 nuove'), findsOneWidget);
    expect(button().onPressed, isNotNull);
    await tester.scrollUntilVisible(find.textContaining('1 file saltato'), 200);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });
}
