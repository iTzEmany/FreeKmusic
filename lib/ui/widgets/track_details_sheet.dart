import 'package:codecore/data/repositories/track_trim.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/text/format_utils.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/traits_providers.dart';
import '../theme/tokens.dart';
import 'cc_sheet.dart';
import 'quality_tag.dart';
import 'track_actions/traits_sheet.dart';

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
            if (artist.isNotEmpty) _row(context, l.fieldArtist, artist),
            if (album.isNotEmpty) _row(context, l.fieldAlbum, album),
            if (hasFile) ...[
              _row(context, l.detailPath, track.path),
              if (track.format.isNotEmpty) _row(context, l.detailFormat, track.format.toUpperCase()),
              Align(alignment: Alignment.centerLeft, child: QualityTag(track)),
              if (track.sizeBytes > 0) _row(context, l.detailSize, '${(track.sizeBytes / 1048576).toStringAsFixed(1)} MB'),
            ],
            if (playedDurationMs(track) > 0) _row(context, l.detailDuration, formatDuration(playedDurationMs(track))),
            if (inLibrary) ...[
              _row(context, l.detailAdded, added),
              _row(context, l.detailPlays, '${track.playCount}'),
            ],
            if (track.kind != kEpisodeKind) _TraitRows(track.id),
            if (track.kind != kEpisodeKind && inLibrary && track.id > 0)
              TextButton.icon(
                onPressed: () => showTraitsSheet(context, [track]),
                icon: const Icon(Icons.speed_rounded),
                label: Text(l.traitsEditTitle),
              ),
          ],
        ),
      ),
    );
  }
}

/// Label beside the value; above it with large text, so neither is squeezed.
Widget _row(BuildContext context, String k, String v) => Padding(
  padding: const EdgeInsets.symmetric(vertical: CcDims.gap2),
  child: MediaQuery.textScalerOf(context).scale(10) >= 15
      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(k), SelectableText(v)])
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [SizedBox(width: 110, child: Text(k)), Expanded(child: SelectableText(v))],
        ),
);

/// Tempo, intensity, voice and language with where each comes from (R-432); unknown ones are left out.
class _TraitRows extends ConsumerWidget {
  const _TraitRows(this.trackId);

  final int trackId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = ref.watch(trackTraitsProvider(trackId)).value;
    if (t == null) return const SizedBox.shrink();
    Widget row(String label, String value, TraitSource source) =>
        _row(context, label, l.traitValue(value, l.traitSource(source.name)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (t.bpm != null) row(l.creditsBpm, l.traitBpm(t.bpm!.round()), t.bpmSource!),
        if (t.level != null)
          row(l.traitIntensity, l.traitLevel(const ['low', 'medium', 'high'][t.level!]), t.levelSource!),
        if (t.sung != null) row(l.traitVoice, t.sung! ? l.traitSung : l.traitInstrumental, t.voiceSource!),
        if (t.langs.isNotEmpty)
          row(l.traitLanguage, t.langs.map(l.traitLanguageName).join(', '), t.langsSource!),
      ],
    );
  }
}
