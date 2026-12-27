import 'dart:async';
import 'dart:io' show File;

import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart' show TracksCompanion;
import '../data/repositories/track_kinds.dart' show kEpisodeKind, kExternalAlbumPrefix;
import '../services/platform/open_files.dart';
import 'database_providers.dart';
import 'library_providers.dart';
import 'player_providers.dart';
import 'player_streams.dart' show PlayContext;

final _outsideController = Provider<StreamController<List<String>>>((ref) {
  final c = StreamController<List<String>>.broadcast();
  ref.onDispose(c.close);
  return c;
});

/// Files opened with the app that sit outside the library folders: the UI offers «Aggiungi alla libreria».
final openOutsideProvider = StreamProvider<List<String>>((ref) => ref.watch(_outsideController).stream);

final _portalController = Provider<StreamController<List<String>>>((ref) {
  final c = StreamController<List<String>>.broadcast();
  ref.onDispose(c.close);
  return c;
});

/// Files opened through the Flatpak documents portal: not playable, the UI says what to do.
final openPortalProvider = StreamProvider<List<String>>((ref) => ref.watch(_portalController).stream);

// Not broadcast: on a cold start `OpenFiles.start` fires before the shell listens, and a
// single-subscription controller keeps those events until the first listener (shortcut: one listener only).
final _playlistsController = Provider<StreamController<List<String>>>((ref) {
  final c = StreamController<List<String>>();
  ref.onDispose(c.close);
  return c;
});

/// .m3u/.m3u8 files opened with the app on the computer: the shell opens their page.
final openPlaylistsProvider = StreamProvider<List<String>>((ref) => ref.watch(_playlistsController).stream);

final openFilesProvider = Provider<OpenFiles>((ref) {
  final folders = ref.read(folderRepositoryProvider);
  return OpenFiles(
    folders: folders.getAll,
    trackAt: ref.read(trackRepositoryProvider).byPath,
    scan: (folder, path) => ref.read(libraryScannerProvider).scanFiles(folder, [path]).drain<void>(),
    play: (tracks) => ref
        .read(playerControllerProvider)
        .playFromList(tracks, 0, context: const PlayContext(PlayContextKind.search)),
    addFolder: (dir) async {
      await folders.add(dir);
      await ref.read(scanStateProvider.notifier).scanAll();
    },
    addExternal: (path) async {
      final st = await File(path).stat();
      final repo = ref.read(trackWriteRepositoryProvider);
      // A kind-1 row (like a downloaded episode): playable, outside the library lists.
      await repo.upsertBatch([
        TracksCompanion.insert(
          path: path,
          title: p.basenameWithoutExtension(path),
          albumKey: '$kExternalAlbumPrefix${p.dirname(path)}',
          format: p.extension(path).replaceFirst('.', '').toLowerCase(),
          sizeBytes: st.size,
          mtimeMs: st.modified.millisecondsSinceEpoch,
          addedAt: DateTime.now().millisecondsSinceEpoch,
          kind: const Value(kEpisodeKind),
        ),
      ]);
      return ref.read(trackRepositoryProvider).byPath(path);
    },
    onOutside: (paths) => ref.read(_outsideController).add(paths),
    onPortal: (paths) => ref.read(_portalController).add(paths),
    onPlaylists: (paths) => ref.read(_playlistsController).add(paths),
  );
});
