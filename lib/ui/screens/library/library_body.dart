import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/folder_actions.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/permission_providers.dart';
import '../../../providers/playlist_delete_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart' show RowsLoading;
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import 'library_shortcuts_section.dart';
import 'scan_status.dart';
import '../settings/log_export_tile.dart' show exportDiagnostics;

/// The buttons; permission and first run put their message on top, a read error and loading take their place.
class LibraryBody extends ConsumerWidget {
  const LibraryBody({super.key});

  List<Widget> _content(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    if (!ref.watch(audioPermissionProvider)) {
      return [EmptyState(
        icon: Icons.lock,
        message: l.libraryNoPermissionTitle,
        help: l.libraryNoPermissionHelp,
        actionLabel: l.libraryAllowAccess,
        onAction: ref.read(audioPermissionProvider.notifier).grant,
        secondaryLabel: l.openSettings,
        onSecondary: openAudioPermissionSettings,
      ), const LibraryShortcutsSection()];
    }
    final playlists = ref.watch(playlistsProvider);
    final albums = ref.watch(albumsProvider);
    final artists = ref.watch(artistsProvider);
    final error = playlists.error ?? albums.error ?? artists.error;
    if (error != null) {
      return [LoadError(
        error,
        playlists.stackTrace ?? albums.stackTrace ?? artists.stackTrace ?? StackTrace.current,
        message: l.libraryReadFailed,
        icon: Icons.error_outline_rounded,
        help: l.logReadFailedHelp,
        secondaryLabel: kDebugMode ? null : l.exportLog,
        onSecondary: () => exportDiagnostics(context, ref),
        onRetry: () {
          ref.invalidate(playlistsProvider);
          ref.invalidate(albumsProvider);
          ref.invalidate(artistsProvider);
        },
      )];
    }
    if (!playlists.hasValue || !albums.hasValue || !artists.hasValue) return const [RowsLoading()];
    final folders = ref.watch(foldersProvider).value;
    if ((ref.watch(trackCountProvider).value ?? 0) == 0 && folders != null && folders.isEmpty) {
      return [EmptyState(
        icon: Icons.create_new_folder_outlined,
        message: l.libraryNoFolderTitle,
        help: l.libraryNoFolderHelp,
        actionLabel: l.addFolder,
        onAction: () => addFolderAndScan(ref),
        secondaryLabel: l.useDefaultFolder,
        onSecondary: () => addDefaultFolderAndScan(ref),
      ), const LibraryShortcutsSection()];
    }
    return const [LibraryShortcutsSection()];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
    padding: EdgeInsets.only(bottom: context.dockInset + CcDims.gap8),
    children: [const ScanStatus(progress: true), ..._content(context, ref)],
  );
}
