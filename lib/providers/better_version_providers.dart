import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/constants.dart' show kEnableYoutube;
import '../core/paths.dart';
import '../services/android/media_deleter.dart';
import '../services/library/app_trash.dart';
import '../services/library/better_version.dart';
import 'database_providers.dart';
import 'library_providers.dart';
import 'settings_providers.dart';
import 'startup_providers.dart' show startupSettledProvider;
import 'youtube_providers.dart' show mediaPublisherProvider, youtubeServiceProvider;

/// «Cerca una versione migliore» needs yt-dlp: full flavor only.
final betterVersionAvailableProvider = Provider<bool>((ref) => kEnableYoutube);

final appTrashProvider = Provider<AppTrash>(
  (ref) => AppTrash(
    supportDir: appSupportDir,
    db: ref.watch(databaseProvider),
    deleteOld: deleteWithSystemDialog, // the same delete path as a replacement
    publishAs: ref.watch(mediaPublisherProvider).publishAs,
  ),
);

/// The files waiting in the trash; invalidate after a restore.
final appTrashEntriesProvider = FutureProvider.autoDispose<List<AppTrashEntry>>(
  (ref) => ref.watch(appTrashProvider).list(),
);

final betterVersionServiceProvider = Provider<BetterVersionService>((ref) {
  return BetterVersionService(
    db: ref.watch(databaseProvider),
    youtube: ref.watch(youtubeServiceProvider),
    reader: ref.watch(tagReaderProvider),
    trash: ref.watch(appTrashProvider),
    supportDir: appSupportDir,
    writeTagsEnabled: () {
      final s = ref.read(settingsProvider);
      return s.writeTagsToFiles && s.tagsAlsoInFile;
    },
    writeTags: (path, changes) async => (await ref.read(safeTagWriterProvider.future)).write(path, changes),
    deleteOld: deleteWithSystemDialog,
    publishAs: ref.watch(mediaPublisherProvider).publishAs,
  );
});

/// Once settled: drops what is 30 days old in `trash/` and `better/`, and finishes the tag writes a crash
/// interrupted (original put back, work files removed). Watched from the root.
final trashSweepStartProvider = Provider<void>((ref) {
  final trash = ref.read(appTrashProvider);
  ref.read(startupSettledProvider.future).then((_) async {
    if (!ref.mounted) return;
    try {
      await trash.sweep();
    } on Object catch (e, st) {
      AppLog.w('trash sweep failed', e, st);
    }
    try {
      await (await ref.read(safeTagWriterProvider.future)).recoverInterrupted();
    } on Object catch (e, st) {
      AppLog.e('tag write recovery failed', e, st);
    }
  });
});
