
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/platform.dart';
import '../services/android/incoming_files.dart';
import '../data/db/app_database.dart' show PlaylistImport;
import '../services/import/imported_playlist.dart';
import '../services/import/import_diff.dart' show ImportDiff;
import '../services/import/import_options.dart';
import 'import_providers.dart';
import 'issue_providers.dart';
import 'settings_providers.dart';

const exportifyAddress = 'https://exportify.net';

/// Opens exportify.net. Answers whether something could open it.
Future<bool> openExportify(WidgetRef ref) =>
    ref.read(linkOpenerProvider).open(exportifyAddress);

/// Writes of the Exportify «Sincronizza» screen.
class ExportifyOps {
  ExportifyOps(this._ref);

  final Ref _ref;

  Future<ImportDiff> previewSync(ImportedPlaylist csv, int playlistId) =>
      _ref.read(playlistImportServiceProvider).previewSync(csv, playlistId);

  /// Imports or syncs each entry in turn (a null playlist = new), with the
  /// options of that playlist's [lastImport]. Returns how many went through.
  Future<int> syncAll(
    List<({ImportedPlaylist csv, int? playlistId})> entries,
    Map<int, PlaylistImport> lastImport,
  ) async {
    final svc = _ref.read(playlistImportServiceProvider);
    var ok = 0;
    for (final e in entries) {
      try {
        final id = e.playlistId;
        final last = id == null ? null : lastImport[id];
        final options = last == null
            ? const ImportOptions()
            : ImportOptions(
                folderPath: last.folderPath,
                numberFiles: last.numberFiles,
                linkOnly: last.linkOnly,
                fetchCovers: last.fetchCovers,
              );
        if (id == null) {
          await svc.start(e.csv, name: e.csv.name);
        } else {
          await svc.sync(e.csv, id, options: options);
        }
        ok++;
      } on Object catch (err, st) {
        AppLog.w('Exportify sync of ${e.csv.name} failed', err, st);
      }
    }
    if (ok > 0) {
      await _ref.read(settingsStoreProvider).writeExportifyLastSyncAt(DateTime.now().millisecondsSinceEpoch);
    }
    return ok;
  }
}

final exportifyOpsProvider = Provider<ExportifyOps>(ExportifyOps.new);

final incomingFilesProvider = Provider<IncomingFiles>((_) => IncomingFiles());

/// Paths of ZIP/CSV files other apps open with Codecore (Android only).
final incomingPathProvider = StreamProvider<String>(
  (ref) => isAndroid
      ? ref.watch(incomingFilesProvider).paths()
      : const Stream<String>.empty(),
);

/// Audio files other apps open with FreeKmusic (Android only), played by `OpenFiles`.
final incomingAudioProvider = StreamProvider<List<String>>(
  (ref) => isAndroid ? ref.watch(incomingFilesProvider).audio() : const Stream<List<String>>.empty(),
);

/// Text (a link, usually) other apps share with Codecore (Android only).
final incomingTextProvider = StreamProvider<IncomingText>(
  (ref) => isAndroid
      ? ref.watch(incomingFilesProvider).texts().map(IncomingText.new)
      : const Stream<IncomingText>.empty(),
);

/// One share event. No `==` on purpose: the same text shared twice must notify twice.
class IncomingText {
  IncomingText(this.text); // not const: each event stays a distinct object
  final String text;
}
