import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/library_providers.dart' show artistsProvider;
import '../../providers/player_streams.dart' show onlineEntriesProvider;
import '../../services/online/catalog/artist_link_resolver.dart';
import 'artist_link_open.dart';
import '../../core/audio/queue_id.dart';

/// The credited artists of [track], one tappable zone per name; separators are
/// plain text. Streamed tracks use the artists of their YouTube Music result.
class ArtistLinks extends ConsumerWidget {
  const ArtistLinks(Track this.track, {super.key, this.style, this.minHeight = 48}) : names = null;

  /// Already split names (a Jam item, which has no [Track]).
  const ArtistLinks.names(List<ArtistName> this.names, {super.key, this.style, this.minHeight = 48}) : track = null;

  final Track? track;
  final List<ArtistName>? names;
  final TextStyle? style;

  /// Height of each tap target.
  final double minHeight;

  List<ArtistName> _trackArtists(WidgetRef ref, Track track) => artistsOfTrack(
    track,
    ref.watch(onlineEntriesProvider)?[QueueId(track.id)]?.result,
    isLibraryArtist: isLibraryArtistIn(ref.watch(artistsProvider).value ?? const []),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artists = names ?? _trackArtists(ref, track!);
    if (artists.isEmpty) {
      return Text(context.l10n.unknownArtist, maxLines: 1, style: style);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final a in artists) ...[
          // flex ~ text length: each part gets what it needs whenever the total fits.
          Flexible(
            flex: a.name.length,
            child: Semantics(
              button: true,
              container: true,
              excludeSemantics: true,
              label: a.name,
              onTap: () => openArtistLink(context, ref, a),
              child: InkWell(
                onTap: () => openArtistLink(context, ref, a),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: minHeight),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: 1,
                    child: Text(
                      a.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (a.sep.isNotEmpty)
            Flexible(flex: a.sep.length, child: Text(a.sep, maxLines: 1, overflow: TextOverflow.clip, style: style)),
        ],
      ],
    );
  }
}
