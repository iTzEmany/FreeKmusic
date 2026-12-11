part of '../track_actions.dart';

class _TrackHeader extends StatelessWidget {
  const _TrackHeader({required this.track, this.downloadKey});

  final Track track;

  /// `source:id` of the song when it can be downloaded: its progress shows under the title.
  final String? downloadKey;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CcDims.gap16,
        CcDims.gap4,
        CcDims.gap16,
        CcDims.gap12,
      ),
      child: Row(
        children: [
          TrackArt(track: track, size: 56),
          const SizedBox(width: CcDims.gap12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.titleSmall,
                ),
                Text(
                  track.artist ?? l.unknownArtist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyMedium,
                ),
                if (track.album != null && track.album!.isNotEmpty)
                  Text(
                    track.album!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodySmall?.copyWith(color: cc.textFaint),
                  ),
                if (downloadKey != null) DownloadBar(entryKey: downloadKey!),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
