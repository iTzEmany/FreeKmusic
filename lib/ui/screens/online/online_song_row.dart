import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../core/online/yt_types.dart';
import '../../../providers/library_overlap_providers.dart';
import '../../../services/online/catalog/library_overlap.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../theme/tokens.dart';
import '../../widgets/track_actions.dart' show showOnlineActions;
import '../../widgets/track_row.dart' show SwipeToQueue, albumRowLarge, trackNumberWidth, trackRowWide;
import '../now_playing/now_playing_screen.dart' show playFromSearchAndOpen, playMixedAndOpen;
import '../../widgets/dislike_sheet.dart' show BlockedArtistMark;
import '../../../core/text/format_utils.dart';
import '../../widgets/net_thumbnail.dart';
import '../../widgets/track_row_selection.dart';
import '../../widgets/library_mark.dart';
import '../../../providers/library_mark_providers.dart';
import 'online_selection_scope.dart';
import '../../../services/jam/jam_models.dart' show jamFullResult;
import '../../widgets/show_msg.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/context_menu.dart' show ContextMenuKey;
import '../../../core/platform.dart' show isDesktop;

export '../../widgets/download_bar.dart' show startOnlineDownloads;

const kOnlineRowHeight = 72.0;

/// The row grows with the text scale so its three text lines never overflow;
/// lists that fix the row extent must use this too.
double onlineRowExtentOf(BuildContext context) =>
    kOnlineRowHeight *
    (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 2.0);

/// Tap on an online row: streams it and opens the player; the controller
/// sends it to the shared queue instead when a Jam is on (D-89), then no player opens.
void tapOnline(BuildContext context, WidgetRef ref, YtResult r) {
  unawaited(
    ref.read(playerControllerProvider).inJam
        ? queueOnline(context, ref, r)
        : playFromSearchAndOpen(context, ref, r),
  );
}

/// The online list a row belongs to; the row's `index` is its place in [songs].
typedef OnlineListSource = ({List<YtResult> songs, PlayContext context, Object listKey});

/// Tap on a row inside an album, playlist or artist list: that list plays from the row with its
/// own context and no radio; in a Jam only the song joins the shared queue.
Future<void> tapOnlineInList(BuildContext context, WidgetRef ref, OnlineListSource list, int index) =>
    ref.read(playerControllerProvider).inJam
        ? queueOnline(context, ref, list.songs[index])
        : playMixedAndOpen(context, ref, [for (final r in list.songs) (track: null, online: r, seedTitle: null)],
            playContext: list.context, index: index, listKey: list.listKey);

/// Swipe or «In coda» on an online row; says so only when it worked.
Future<void> queueOnline(
  BuildContext context,
  WidgetRef ref,
  YtResult r,
) async {
  final ctrl = ref.read(playerControllerProvider);
  final full = ctrl.jamQueueFull;
  try {
    await ctrl.enqueueOnline(r);
  } on Object catch (e, st) {
    AppLog.w('enqueue online failed for ${r.indexKey}', e, st);
    return;
  }
  if (context.mounted) showQueued(context, full ? jamFullResult : null);
}

/// A song of an artist page, an album or a long list: the row, with its
/// «+»/check mark and the pick state of list [selectionKey]
/// (the song is id [index] of that list).
class OnlineSongTile extends ConsumerWidget {
  const OnlineSongTile({
    super.key,
    required this.result,
    required this.index,
    required this.selectionKey,
    this.overlap,
    this.number,
    this.inAlbum,
    this.list,
    this.onTap,
    this.coverUrl,
    this.albumArtist,
    this.albumAsSubtitle = false,
  });

  /// See [OnlineSongRow].
  final String? coverUrl, albumArtist;
  final bool albumAsSubtitle;

  final YtResult result;
  final int index;
  final String selectionKey;

  /// The library's songs of the artist: a match (a file, another video) is marked.
  final LibraryOverlap? overlap;

  /// Place on the record, shown before the picture.
  final int? number;

  /// See [OnlineSongRow.inAlbum].
  final bool? inAlbum;

  /// The list the row plays when tapped; null: it plays alone with similar songs.
  final OnlineListSource? list;

  final VoidCallback? onTap; // replaces the tap (external collections)

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pick = watchOnlinePick(
      ref,
      selectionKey,
      index,
      play: onTap ?? () => list == null ? tapOnline(context, ref, result) : tapOnlineInList(context, ref, list!, index),
    );
    return OnlineSongRow(
      result: result,
      mark: overlap?.mark(result) ?? MarkSubject.online(result),
      selecting: pick.selecting,
      selected: pick.selected,
      position: pick.position,
      number: number,
      inAlbum: inAlbum,
      coverUrl: coverUrl,
      albumArtist: albumArtist,
      albumAsSubtitle: albumAsSubtitle,
      onTap: pick.onTap,
      onLongPress: pick.onLongPress,
      onQueue: () => queueOnline(context, ref, result),
      onMore: () => showOnlineActions(context, ref, result),
      onMoreAt: (at) => showOnlineActions(context, ref, result, at: at),
    );
  }
}

/// One online song: picture with its «+»/check mark, title, artist and length, an optional
/// extra button, 72 px tall.
class OnlineSongRow extends StatelessWidget {
  const OnlineSongRow({
    super.key,
    required this.result,
    required this.mark,
    this.listen,
    this.selecting = false,
    this.selected = false,
    this.position,
    this.onTap,
    this.onLongPress,
    this.onQueue,
    this.onMore,
    this.onMoreAt,
    this.onArtistTap,
    this.number,
    this.inAlbum,
    this.note,
    this.tagLine,
    this.coverUrl,
    this.albumArtist,
    this.albumAsSubtitle = false,
    this.inTable = false,
  });

  /// Among `TrackRow`s: their end margin, muted ⋮ and hairline; a wide row also their number and heart columns.
  final bool inTable;

  /// Picture when the song has none of its own (the album's cover).
  final String? coverUrl;

  /// The artist of the album shown: the artist line is hidden when it is the same.
  final String? albumArtist;

  /// The line under the title shows the album instead of the artist.
  final bool albumAsSubtitle;

  final YtResult result;
  final MarkSubject mark;

  /// An extra button before the ⋮ (hidden while picking).
  final Widget? listen;

  /// While picking, a tick box leads the row and a tap picks or drops it.
  final bool selecting, selected;

  /// Place in the order of the picks (1-based) of a picked row.
  final int? position;
  final VoidCallback? onTap, onLongPress;

  /// Swipe to the right (not from the edge, D-59) and the ⋮ menu; neither
  /// while picking.
  final VoidCallback? onQueue, onMore;

  /// Desktop: right click on the row and the ⋮ open a menu at that global point; [onMore] is the phone's sheet.
  final void Function(Offset position)? onMoreAt;

  /// Makes the artist's name a button that opens the artist.
  final VoidCallback? onArtistTap;

  /// Place on the record, shown before a smaller picture.
  final int? number;

  /// An album row (number slot, 40 dp cover, no artist and album columns); null: when there is a [number].
  final bool? inAlbum;

  bool get _album => inAlbum ?? number != null;

  /// A line under the artist.
  final String? note;

  /// A small line of its own under the artist (where the song comes from).
  final Widget? tagLine;

  /// The number on the record (album rows), then the cover with its mark in a 48 dp target.
  Widget _leading(BuildContext context, bool table) {
    final cc = context.cc;
    final size = _album ? 40.0 : CcDims.gap48;
    Widget picture = NetThumbnail(url: result.thumbnailUrl ?? coverUrl, width: size, height: size, icon: Icons.music_note);
    if (selecting) {
      picture = Stack(
        alignment: Alignment.center,
        children: [
          picture,
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: cc.bg.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(CcDims.rList),
            ),
          ),
          SelectionBox(selected: selected, position: position, size: 40),
        ],
      );
    }
    if (_album) picture = SizedBox.square(dimension: CcDims.gap48, child: Center(child: picture));
    final cover = selecting
        ? picture
        : LibraryMark(subjects: [mark], coverMargin: (CcDims.gap48 - size) / 2, child: picture);
    if (!_album && !(inTable && table)) return cover;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: trackNumberWidth(context, wide: table),
          child: Text(
            number == null ? '' : '$number',
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
        cover,
      ],
    );
  }

  List<Widget> _tableCells(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return [
      // An album page has no artist and album columns: they would repeat the header.
      if (!_album) ...[
        const SizedBox(width: CcDims.gap12),
        Expanded(
          flex: 3,
          child: _ArtistCell(result: result, onArtistTap: onArtistTap),
        ),
        const SizedBox(width: CcDims.gap12),
        Expanded(
          flex: 3,
          child: Text(
            result.album ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.bodyMedium,
          ),
        ),
      ],
      SizedBox(
        width: 56,
        child: Text(
          result.duration == null
              ? ''
              : formatDuration(result.duration!.inMilliseconds),
          textAlign: TextAlign.center,
          style: theme.labelSmall?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    ];
  }

  Widget _moreButton(BuildContext context) {
    if (onMore == null || selecting) return const SizedBox(width: CcDims.gap8);
    final l = context.l10n;
    return Builder(
      builder: (context) => IconButton(
        tooltip: CatalogAction.more.label(l),
        icon: Icon(CatalogAction.more.icon, color: inTable ? context.cc.textMuted : null),
        onPressed: onMoreAt != null && isDesktop
            ? () {
                final b = context.findRenderObject()! as RenderBox;
                onMoreAt!(b.localToGlobal(Offset(0, b.size.height)));
              }
            : onMore,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final row = Semantics(
      selected: selecting ? selected : null,
      value: selected
          ? (position == null ? l.selectedRow : l.selectedRowAt(position!))
          : null,
      child: Material(
        color: selected
            ? cc.accentSoft.withValues(alpha: 0.16)
            : Colors.transparent,
        child: ContextMenuKey(
          onOpen: (p) => selecting ? null : onMoreAt?.call(p),
          child: GestureDetector(
            excludeFromSemantics: true,
            onSecondaryTapDown: onMoreAt == null || selecting
                ? null
                : (d) => onMoreAt!(d.globalPosition),
            child: InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              child: SizedBox(
                height: onlineRowExtentOf(context),
                child: LayoutBuilder(
                  builder: (context, box) {
                    // The columns of a `TrackTable` row: title, artist, album, length.
                    final table = trackRowWide(context, box.maxWidth);
                    final albumTable = table && _album;
                    final aligned = albumTable || (table && inTable);
                    final end = aligned || inTable;
                    final content = Row(
                  children: [
                    const SizedBox(width: CcDims.margin),
                    _leading(context, table),
                    const SizedBox(width: CcDims.gap12),
                    Expanded(
                      flex: table ? 5 : 1,
                      child: _SongText(
                        result: result,
                        onArtistTap: onArtistTap,
                        note: note,
                        tagLine: tagLine,
                        table: table,
                        inAlbum: _album,
                        albumArtist: albumArtist,
                        albumAsSubtitle: albumAsSubtitle,
                      ),
                    ),
                    if (table) ..._tableCells(context),
                    // The heart column of a library row, so an album table lines up.
                    if (aligned) SizedBox(width: 40, child: listen) else ?listen,
                    if (end && (onMore == null || selecting))
                      const SizedBox(width: CcDims.gap48)
                    else
                      _moreButton(context),
                    if (end) const SizedBox(width: CcDims.margin),
                  ],
                    );
                    if (!inTable) return content;
                    return Stack(
                      fit: StackFit.passthrough,
                      children: [
                        // The hairline of a `TrackRow`: from the text on.
                        PositionedDirectional(
                          start: CcDims.margin + (table ? 0 : CcDims.gap48 + CcDims.gap12),
                          end: CcDims.margin,
                          bottom: 0,
                          height: 1,
                          child: ColoredBox(color: cc.separator),
                        ),
                        content,
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (onQueue == null || selecting) return row;
    return SwipeToQueue(
      swipeKey: 'swipe-online-${result.indexKey}',
      onQueue: onQueue!,
      child: row,
    );
  }
}

class _SongText extends StatelessWidget {
  const _SongText({
    required this.result,
    required this.onArtistTap,
    required this.note,
    required this.tagLine,
    required this.table,
    required this.inAlbum,
    required this.albumArtist,
    required this.albumAsSubtitle,
  });

  final bool inAlbum, albumAsSubtitle;
  final String? albumArtist;

  /// Wide table row: the artist and the length have columns of their own.
  final bool table;
  final YtResult result;
  final VoidCallback? onArtistTap;
  final String? note;
  final Widget? tagLine;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final length = result.duration == null
        ? null
        : formatDuration(result.duration!.inMilliseconds);
    final artist = result.artists.isEmpty ? '' : result.artists.first;
    String norm(String s) => s.trim().toLowerCase();
    final name = artist.isEmpty ? result.channel : artist;
    final sameArtist = albumArtist != null && norm(name) == norm(albumArtist!);
    final linked = !albumAsSubtitle && !sameArtist && onArtistTap != null && artist.isNotEmpty;
    final who = albumAsSubtitle
        ? result.album
        : sameArtist
        ? null
        : albumArtist != null
        ? name
        : result.channel;
    // A table has its own artist and length columns; an album table only the length.
    final meta = table
        ? (sameArtist ? '' : name)
        : [if (!linked) ?who, ?length].join(', ');
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          result.title,
          maxLines: inAlbum && !table && albumRowLarge(context) ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: theme.bodyLarge,
        ),
        if (!table || (inAlbum && !sameArtist))
        Row(
          children: [
            // The source chip (tagLine) already says where it comes from: one marker per row.
            if (tagLine == null && !table) ...[
              Icon(
                Icons.smart_display_rounded,
                key: ValueKey('from-${result.source.name}'),
                size: 14,
                color: cc.textMuted,
              ),
              const SizedBox(width: CcDims.gap4),
            ],
            if (linked && !table)
              Flexible(
                child: InkWell(
                  key: ValueKey('artist-link-${result.id}'),
                  onTap: onArtistTap,
                  child: Text(
                    artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodyMedium?.copyWith(
                      color: cc.accentSoft,
                      decoration: TextDecoration.underline,
                      decorationColor: cc.accentSoft,
                    ),
                  ),
                ),
              ),
            if (artist.isNotEmpty && !table) BlockedArtistMark(artist),
            if (meta.isNotEmpty && linked && !table) const SizedBox(width: CcDims.gap8),
            if (meta.isNotEmpty)
              Flexible(
                fit: linked && !table ? FlexFit.loose : FlexFit.tight,
                child: Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyMedium,
                ),
              ),
          ],
        ),
        if (note != null)
          Text(
            note!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.labelSmall?.copyWith(color: cc.textMuted),
          )
        else
          ?tagLine,
      ],
    );
  }
}

/// The artist of a wide row: a link when the page can open it, else the artist (or the channel).
class _ArtistCell extends StatelessWidget {
  const _ArtistCell({required this.result, required this.onArtistTap});

  final YtResult result;
  final VoidCallback? onArtistTap;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final style = Theme.of(context).textTheme.bodyMedium;
    final artist = result.artists.isEmpty ? '' : result.artists.first;
    if (onArtistTap == null || artist.isEmpty) {
      return Text(
        artist.isEmpty ? result.channel : artist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        key: ValueKey('artist-link-${result.id}'),
        onTap: onArtistTap,
        child: Text(
          artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style?.copyWith(
            color: cc.accentSoft,
            decoration: TextDecoration.underline,
            decorationColor: cc.accentSoft,
          ),
        ),
      ),
    );
  }
}
