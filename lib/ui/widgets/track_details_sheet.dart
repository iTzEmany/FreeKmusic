import 'package:codecore/data/repositories/track_trim.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/text/format_utils.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart';
import '../../l10n/l10n_ext.dart';
import '../theme/tokens.dart';
import 'cc_sheet.dart';
import 'quality_tag.dart';

/// The «Dettagli» of any track row: the fields follow the kind of row, so a streamed song
/// shows no file path, format or size and a result not in the library no counters.
Future<void> showTrackDetails(BuildContext context, Track track) =>
    showCcSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => TrackDetailsSheet(track: track),
    );

class TrackDetailsSheet extends StatelessWidget {
  const TrackDetailsSheet({super.key, required this.track});

  final Track track;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // A file on the device: music, or an episode already downloaded (not a stream or a URL).
    final hasFile = track.kind != kStreamKind && !track.path.startsWith('http');
    // Counters only for rows that belong to the library (a result not saved is a throwaway row).
    final inLibrary = track.kind != kStreamKind || track.saved;
    final artist = track.artist ?? '';
    final album = track.album ?? '';
    final added = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .format(DateTime.fromMillisecondsSinceEpoch(track.addedAt));
    Widget row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: CcDims.gap2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [SizedBox(width: 110, child: Text(k)), Expanded(child: SelectableText(v))],
      ),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(CcDims.gap16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(track.title, style: Theme.of(context).textTheme.titleMedium),
            ),
            const SizedBox(height: CcDims.gap8),
            if (artist.isNotEmpty) row(l.fieldArtist, artist),
            if (album.isNotEmpty) row(l.fieldAlbum, album),
            if (hasFile) ...[
              row(l.detailPath, track.path),
              if (track.format.isNotEmpty) row(l.detailFormat, track.format.toUpperCase()),
              Align(alignment: Alignment.centerLeft, child: QualityTag(track)),
              if (track.sizeBytes > 0) row(l.detailSize, '${(track.sizeBytes / 1048576).toStringAsFixed(1)} MB'),
            ],
            if (playedDurationMs(track) > 0) row(l.detailDuration, formatDuration(playedDurationMs(track))),
            if (inLibrary) ...[
              row(l.detailAdded, added),
              row(l.detailPlays, '${track.playCount}'),
            ],
          ],
        ),
      ),
    );
  }
}
