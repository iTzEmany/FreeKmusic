import '../../core/app_log.dart';
import '../../data/repositories/import_repository.dart';
import '../../data/db/app_database.dart' show PlaylistImport;

/// A crashed import loop must not leave imports «running» with nobody working on them: they are paused
/// and [onPaused] tells the user (the «failing» event offers «Riprendi»).
Future<void> pauseAfterCrash(
  Object error,
  StackTrace stack,
  Future<List<PlaylistImport>> Function() running,
  ImportRepository imports,
  void Function(int id) onPaused,
) async {
  AppLog.e('import loop crashed', error, stack);
  try {
    for (final imp in await running()) {
      try {
        await imports.setStatus(imp.id, ImportStatus.paused);
        onPaused(imp.id);
      } on Object catch (e, st) {
        AppLog.e('import loop crash: could not pause import ${imp.id}', e, st); // the others still get paused
      }
    }
  } on Object catch (e, st) {
    AppLog.e('import loop crash: could not pause the imports', e, st);
  }
}
