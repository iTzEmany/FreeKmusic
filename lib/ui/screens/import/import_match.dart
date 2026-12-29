import 'package:material_ui/material_ui.dart';

import '../../../core/online/yt_types.dart';
import '../../../core/text/format_utils.dart';
import '../../../core/text/song_key.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/import/import_candidate.dart';
import '../../theme/tokens.dart';

/// What a candidate differs in from the song of the file, in words.
typedef MatchDiff = ({String text, bool off});

/// Only what helps to decide (F-1938): the version and a length more than 5 s away.
MatchDiff matchDiff(AppLocalizations l, PlaylistImportItem it, ImportCandidate c) {
  final want = it.durationMs;
  final secs = want == null || c.durationSec == null ? null : c.durationSec! - (want / 1000).round();
  final parts = <String>[];
  if (mixDiffers(it.title, c.title)) {
    final word = _version.firstMatch(c.title)?[0];
    parts.add(word == null || _version.hasMatch(it.title) ? l.importDiffOtherVersion : l.importDiffVersion(word.toLowerCase()));
  }
  if (secs != null && secs.abs() > 5) {
    parts.add(secs > 0 ? l.importDiffLonger(secs) : l.importDiffShorter(-secs));
  }
  if (parts.isNotEmpty) return (text: parts.join(', '), off: true);
  return (text: secs == null ? '' : l.importDiffSameLength, off: false);
}

final _version = RegExp(r'\b(live|remix|acoustic|demo|instrumental|karaoke|unplugged|extended)\b', caseSensitive: false);

/// «3:16», or nothing when the length is unknown.
String candidateLength(ImportCandidate c) => c.durationSec == null ? '' : formatDuration(c.durationSec! * 1000);

/// The channel without YouTube's « - Topic», which says nothing.
String candidateChannel(AppLocalizations l, ImportCandidate c) => [
  if (c.source == MediaSource.soundcloud) l.searchSourceSoundcloud,
  c.channel.replaceFirst(RegExp(r'\s-\sTopic$'), ''),
].join(', ');

/// The line under a candidate that says what does not match, or that it does.
class MatchDiffText extends StatelessWidget {
  const MatchDiffText(this.diff, {super.key});

  final MatchDiff diff;

  @override
  Widget build(BuildContext context) => Text(
    diff.text,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: diff.off ? context.cc.error : context.cc.textMuted,
      fontWeight: FontWeight.w700,
    ),
  );
}

/// The box of one song, on its own Material so that the ink of its rows shows.
class MatchCard extends StatelessWidget {
  const MatchCard({super.key, required this.padding, required this.child});

  final double padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
    child: Material(
      color: context.cc.surface1,
      borderRadius: BorderRadius.circular(CcDims.rCard),
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    ),
  );
}
