import 'package:material_ui/material_ui.dart';

import '../../data/db/app_database.dart';
import '../theme/app_theme.dart' show trackRowExtentOf;
import 'motion.dart';
import 'track_actions.dart' show TrackAction;
import 'track_row.dart';
import 'track_row_selection.dart';
import 'track_table_header.dart';

export 'track_table_header.dart';

/// The one list of tracks for a wide window: a pinned header with sortable
/// columns over `LiveTrackRow`s with an artist column, locale or online alike.
/// Below the wide breakpoint (or in a narrow pane) it is the plain list of
/// rows of the phone. A sliver: put it in a `CustomScrollView`.
///
/// [tracks] are in the order shown: tapping a row calls [onPlay] with that
/// track and its place in them, and the queue has to be that list.
class TrackTable extends StatelessWidget {
  const TrackTable({
    super.key,
    required this.tracks,
    required this.compact,
    required this.onPlay,
    this.selection,
    this.sort,
    this.onSort,
    this.lead,
    this.inAlbum = false,
    this.albumArtist,
  });

  /// The songs of one album: number, title and duration columns, the artist under the title
  /// only when it is not [albumArtist].
  final bool inAlbum;
  final String? albumArtist;

  final List<Track> tracks;
  final bool compact;
  final void Function(Track track, int index) onPlay;

  /// Makes the rows pickable (Ctrl / Shift + click, long press on a phone).
  final RowSelection? selection;

  /// The sorted column and the click on a header ([onSort] null: not clickable).
  final TableSort? sort;
  final ValueChanged<TableColumn>? onSort;

  /// First entry of a row's menu.
  final TrackAction? Function(Track track)? lead;

  @override
  Widget build(BuildContext context) {
    final extent = trackRowExtentOf(context, compact);
    return SliverMainAxisGroup(
      slivers: [
        TrackTableHeaderSliver(compact: compact, inAlbum: inAlbum, sort: sort, onSort: onSort),
        SliverClipRect(
          sliver: EntranceScope(
            child: SliverFixedExtentList(
              itemExtent: extent,
              delegate: SliverChildBuilderDelegate(
                childCount: tracks.length,
                (_, i) => EnterOnce(
                  index: i,
                  child: LiveTrackRow(
                    track: tracks[i],
                    compact: compact,
                    selection: selection,
                    index: i + 1,
                    variant: inAlbum ? TrackRowVariant.album : TrackRowVariant.standard,
                    albumArtist: albumArtist,
                    artistColumn: !inAlbum,
                    lead: lead?.call(tracks[i]),
                    onTap: () => onPlay(tracks[i], i),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
