import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart';
import '../../../data/sort_spec.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/folder_ops.dart';
import '../../../providers/playlist_ops.dart';
import '../../../providers/track_ops.dart';
import '../../../services/export/playlist_exporter.dart';
import '../../../services/export/save_file.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/playlist_cover.dart';
import '../../widgets/show_msg.dart';

class ExportChoice {
  const ExportChoice(this.format, this.relative);

  final ExportFormat format;

  /// Only ever true for M3U8.
  final bool relative;
}

/// «Esporta playlist»: the format and, for M3U8, relative paths. [playlist]
/// null means all the playlists, in one ZIP.
class ExportSheet extends StatefulWidget {
  const ExportSheet({super.key, this.playlist});

  final ({String name, int count, List<String> coverKeys})? playlist;

  static Future<ExportChoice?> show(
    BuildContext context, {
    ({String name, int count, List<String> coverKeys})? playlist,
  }) => showCcSheet<ExportChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ExportSheet(playlist: playlist),
  );

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  ExportFormat _format = ExportFormat.m3u8;
  bool _relative = false;

  String _hint(AppLocalizations l, ExportFormat f) => switch (f) {
    ExportFormat.m3u8 => l.exportM3u8Hint,
    ExportFormat.csv => l.exportCsvHint,
    ExportFormat.json => l.exportJsonHint,
  };

  Widget _header(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final muted = theme.bodySmall?.copyWith(color: context.cc.textMuted);
    final p = widget.playlist;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(p == null ? l.exportAllPlaylists : l.exportPlaylistTitle, style: theme.titleMedium),
          ),
          const SizedBox(height: CcDims.gap8),
          if (p == null)
            Text(l.exportAllHint, style: muted)
          else
            MergeSemantics(
              child: Row(
                children: [
                  PlaylistCover(size: 48, coverKeys: p.coverKeys),
                  const SizedBox(width: CcDims.gap12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.titleSmall),
                        Text(l.tracksCount(p.count), style: muted),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context),
            // Same radio rows as «Ordina per».
            for (final f in ExportFormat.values)
              Semantics(
                inMutuallyExclusiveGroup: true,
                checked: f == _format,
                child: ListTile(
                  key: ValueKey(f),
                  horizontalTitleGap: CcDims.gap12,
                  leading: Icon(
                    f == _format ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                    color: f == _format ? cc.accent : cc.textMuted,
                  ),
                  title: Text(f.extension.toUpperCase()),
                  subtitle: Text(_hint(l, f)),
                  selected: f == _format,
                  selectedColor: cc.text,
                  onTap: () => setState(() => _format = f),
                ),
              ),
            if (_format == ExportFormat.m3u8) ...[
              const Divider(height: 1),
              SwitchListTile(
                value: _relative,
                onChanged: (v) => setState(() => _relative = v),
                title: Text(l.exportRelativePaths),
                subtitle: Text(l.exportRelativeHint),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap12, CcDims.margin, CcDims.margin),
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: CcDims.gap8,
                overflowSpacing: CcDims.gap8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l.cancel),
                  ),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(
                      context,
                      ExportChoice(_format, _relative && _format == ExportFormat.m3u8),
                    ),
                    icon: const Icon(Icons.file_upload_outlined),
                    label: Text(l.exportAction),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for the format, then saves the playlist where the user chooses.
Future<void> exportPlaylistFlow(
  BuildContext context,
  WidgetRef ref, {
  required Playlist playlist,
  required String name,
  required List<Track> tracks,
}) async {
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  if (tracks.isEmpty) {
    showMsgOn(messenger, l.exportEmpty);
    return;
  }
  final choice = await ExportSheet.show(
    context,
    playlist: (
      name: name,
      count: tracks.length,
      coverKeys: playlistCoverKeys(playlist.coverKey, [for (final t in tracks) t.coverKey]),
    ),
  );
  if (choice == null) return;
  try {
    final text = renderPlaylist(
      choice.format,
      name: name,
      createdAt: playlist.createdAt,
      coverKey: playlist.coverKey,
      tracks: tracks,
      isrcByTrack: await ref.read(playlistOpsProvider).isrcByTrack(playlist.id),
      folders: await ref.read(folderOpsProvider).paths(),
      relativePaths: choice.relative,
    );
    final saved = await saveBytes(
      exportFileName(name, choice.format),
      utf8.encode(text),
      mimeType: choice.format.mimeType,
    );
    if (saved) showMsgOn(messenger, l.exportSaved);
  } on Object catch (e, st) {
    AppLog.e('export playlist failed', e, st);
    showMsgOn(messenger, l.exportFailed);
  }
}

/// One file per playlist (and one for the favourites, when there are any)
/// in [format]. [favoritesName] is the name the UI gives the favourites.
Future<Archive> buildPlaylistsArchive(
  WidgetRef ref, {
  required ExportFormat format,
  required bool relativePaths,
  required String favoritesName,
}) async {
  final folders = await ref.read(folderOpsProvider).paths();
  final plOps = ref.read(playlistOpsProvider);
  final archive = Archive();
  final used = <String>{};
  void add(
    String name,
    int createdAt,
    String? coverKey,
    List<Track> tracks,
    Map<int, String> isrcs,
  ) {
    final text = renderPlaylist(
      format,
      name: name,
      createdAt: createdAt,
      coverKey: coverKey,
      tracks: tracks,
      isrcByTrack: isrcs,
      folders: folders,
      relativePaths: relativePaths,
    );
    var file = exportFileName(name, format);
    for (var n = 2; !used.add(file); n++) {
      file = exportFileName('$name $n', format);
    }
    archive.addFile(ArchiveFile.bytes(file, utf8.encode(text)));
  }

  for (final p in await plOps.visible()) {
    add(
      p.name,
      p.createdAt,
      p.coverKey,
      await plOps.tracksOf(p.id),
      await plOps.isrcByTrack(p.id),
    );
  }
  final favorites = await ref.read(trackOpsProvider).favorites(sort: SortSpec.personal);
  if (favorites.isNotEmpty) {
    add(
      favoritesName,
      DateTime.now().millisecondsSinceEpoch,
      null,
      favorites,
      const {},
    );
  }
  return archive;
}

/// «Esporta tutte le playlist»: one file per playlist (favourites included)
/// in the chosen format, all in a zip.
Future<void> exportAllPlaylistsFlow(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final choice = await ExportSheet.show(context);
  if (choice == null) return;
  try {
    final archive = await buildPlaylistsArchive(
      ref,
      format: choice.format,
      relativePaths: choice.relative,
      favoritesName: l.navFavorites,
    );
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    final saved = await saveBytes(
      'freekmusic-playlists-$stamp.zip',
      Uint8List.fromList(ZipEncoder().encode(archive)),
      mimeType: 'application/zip',
    );
    if (saved) showMsgOn(messenger, l.exportSaved);
  } on Object catch (e, st) {
    AppLog.e('export all playlists failed', e, st);
    showMsgOn(messenger, l.exportFailed);
  }
}
