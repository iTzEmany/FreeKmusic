import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../providers/player_streams.dart' show onlineEntriesProvider;
import '../../core/online/google_thumb.dart';
import '../theme/tokens.dart';
import 'cover_image.dart';
import 'net_thumbnail.dart';
import 'radio_art.dart';
import '../../data/repositories/track_kinds.dart';

/// The picture of a track: the cover of a library track, the thumbnail of
/// the registry for a streamed one (negative id).
class TrackArt extends ConsumerWidget {
  const TrackArt({
    super.key,
    required this.track,
    required this.size,
    this.radius = CcDims.rList,
    this.heroTag,
    this.semanticLabel,
  });

  final Track track;
  final double size, radius;
  final Object? heroTag;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Shadow rows (kind 2, positive id) have a real cover; only registry ids are online.
    if (!track.queueId.isOnline) {
      return CoverImage(coverKey: track.coverKey, size: size, radius: radius, heroTag: heroTag, semanticLabel: semanticLabel);
    }
    final online = ref.watch(onlineEntriesProvider);
    final radio = online?.radioOf(QueueId(track.id))?.station;
    if (radio != null) {
      final art = RadioArt(station: radio, size: size, radius: radius);
      return coverSemantics(heroTag == null ? art : coverHero(heroTag!, art), semanticLabel);
    }
    final url = online?[QueueId(track.id)]?.result.thumbnailUrl;
    final px = (size * MediaQuery.devicePixelRatioOf(context)).round();
    Widget image = NetThumbnail(
      url: url == null ? null : googleThumbAt(url, px),
      width: size,
      height: size,
      radius: radius,
      icon: Icons.cloud_outlined,
    );
    if (heroTag != null) image = coverHero(heroTag!, image);
    return coverSemantics(image, semanticLabel);
  }
}
