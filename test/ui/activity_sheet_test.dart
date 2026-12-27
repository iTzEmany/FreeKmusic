// «Ferma tutto» and «Annulla tutto» live in the Activity sheet (269.7).
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/import_repository.dart' show ImportStatus;
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/services/import/playlist_import_service.dart';
import 'package:codecore/ui/screens/activity/imports_bulk_row.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

PlaylistImport _imp(ImportStatus s) => PlaylistImport(
      id: 1, playlistId: 1, sourceName: 'S', status: s.index, createdAt: 0,
      sourceKind: 'exportify', folderPath: null, numberFiles: false, linkOnly: false, planFirst: false, fetchCovers: false,
    );

void main() {
  Future<_Svc> pump(WidgetTester tester, List<PlaylistImport> imports, {bool failing = false}) async {
    final svc = _Svc()..failing = failing;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        unfinishedImportsProvider.overrideWith((ref) => Stream.value(imports)),
        playlistImportServiceProvider.overrideWithValue(svc),
      ],
      child: const MaterialApp(
        locale: Locale('it'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ImportsBulkRow()),
      ),
    ));
    await tester.pump();
    return svc;
  }

  testWidgets('hidden without imports; «Ferma tutto» only while one runs', (tester) async {
    await pump(tester, const []);
    expect(find.byType(TextButton), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await pump(tester, [_imp(ImportStatus.paused)]);
    expect(find.byKey(const ValueKey('pause-all')), findsNothing);
    expect(find.byKey(const ValueKey('cancel-all')), findsOneWidget);
  });

  testWidgets('both act on all imports, the second after asking', (tester) async {
    final svc = await pump(tester, [_imp(ImportStatus.running)]);
    await tester.tap(find.text('Ferma tutto'));
    expect(svc.paused, 1);
    await tester.tap(find.text('Annulla tutto'));
    await tester.pumpAndSettle();
    expect(svc.cancelled, 0, reason: 'asks first');
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Annulla tutto')));
    await tester.pumpAndSettle();
    expect(svc.cancelled, 1);
  });

  testWidgets('a dismissed «Annulla tutto» cancels nothing', (tester) async {
    final svc = await pump(tester, [_imp(ImportStatus.running)]);
    await tester.tap(find.text('Annulla tutto'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(2, 2)); // outside the dialog
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(svc.cancelled, 0);
  });

  testWidgets('a failing bulk action is shown, not thrown', (tester) async {
    final svc = await pump(tester, [_imp(ImportStatus.running)], failing: true);
    await tester.tap(find.text('Ferma tutto'));
    await tester.pump();
    expect(svc.paused, 1);
    expect(find.textContaining('non riuscita su alcune importazioni'), findsOneWidget);
  });
}
