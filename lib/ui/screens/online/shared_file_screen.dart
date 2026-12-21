import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../core/share/share_fragment.dart' show SharedFragment, SharedKind, SharedRow;
import '../../../data/db/app_database.dart' show Playlist;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/online_collection_providers.dart' show SharedRef;
import '../../../services/share/shared_m3u8_reader.dart';
import '../../shell/shell_nav.dart';
import '../../widgets/collection_header.dart' show sharedShufflePill;
import '../../widgets/show_msg.dart';
import '../now_playing/now_playing_screen.dart' show playMixedAndOpen;
import '../playlists/playlist_detail_screen.dart';
import 'shared_page_parts.dart' show SharedFileInfo;
import 'shared_playlist_view.dart';

/// The page of a received .m3u8 (245.5): the shared-playlist page of phase 244 with the file's rows, «Importa» instead
/// of «Salva», and the metadata and lyrics of the file written into the imported rows, only where they are empty.
class SharedFileScreen extends StatelessWidget {
  const SharedFileScreen(this.file, {required this.fileName, this.from, super.key});

  final SharedM3u8 file;
  final String fileName;
  final String? from;

  @override
  Widget build(BuildContext context) {
    final fragment = SharedFragment(SharedKind.playlist, file.name, [
      for (final r in file.rows)
        r.videoId != null
            ? SharedRow.id(r.videoId!, artist: r.artist, title: r.title, seconds: r.seconds)
            : SharedRow.search(r.artist, r.title, seconds: r.seconds),
    ]);
    return SharedPlaylistView(
      SharedRef(fragment),
      play: playMixedAndOpen,
      shuffle: sharedShufflePill,
      file: SharedFileInfo(
        fileName: fileName,
        from: from,
        totalRows: file.totalRows,
        metas: [for (final r in file.rows) r.meta],
        openPlaylist: _openPlaylist,
      ),
    );
  }

  static void _openPlaylist(BuildContext context, WidgetRef ref, Playlist row) =>
      ShellNav.openOnTop<void>(context, ref, PlaylistDetailScreen(playlist: row));
}

/// Opens the page of the .m3u/.m3u8 at [path] (a file the user opened or received). [from] says where it came
/// from (a folder name, shown in the chip; none when null). A file that cannot be read or has no tracks only says so.
Future<void> openSharedFile(BuildContext context, WidgetRef ref, String path, {String? from}) async {
  final read = await readSharedM3u8File(path);
  if (!context.mounted) return;
  final l = context.l10n;
  if (read == null) return showMsg(context, l.sharedFileUnreadable);
  if (read.rows.isEmpty) return showMsg(context, l.sharedFileEmpty);
  await ShellNav.openOnTop<void>(context, ref, SharedFileScreen(read, fileName: p.basename(path), from: from));
}
