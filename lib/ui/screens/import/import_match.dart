import 'package:material_ui/material_ui.dart';

import '../../../core/artist_key.dart';
import '../../../core/online/yt_types.dart';
import '../../../core/text/format_utils.dart';
import '../../../core/text/song_key.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/import_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/import/import_candidate.dart';
import '../../theme/tokens.dart';

/// What a candidate differs in from the song of the file, in words.
typedef MatchDiff = ({String text, bool off, bool same});

/// Only what helps to decide (F-1938): the version and a length more than 5 s away.
/// [same] is claimed only when the lengths were compared; with an unknown length
/// a title with no word in common is doubtful.
MatchDiff matchDiff(AppLocalizations l, PlaylistImportItem it, ImportCandidate c) {
  // A length of 0 is an unknown one.
  final want = (it.durationMs ?? 0) > 0 ? (it.durationMs! / 1000).round() : null;
  final got = (c.durationSec ?? 0) > 0 ? c.durationSec : null;
  final secs = want == null || got == null ? null : got - want;
  // «Artist - Title»: what follows that dash is the title, not a version marker.
  var title = c.title;
  final credit = _credit.firstMatch(title);
  if (credit != null && it.artistList.any((a) => matchKey(a) == matchKey(credit[1]!))) {
    title = title.substring(credit.end);
  }
  final parts = <String>[];
  if (mixDiffers(it.title, title)) {
    final asked = mixMarkers(it.title);
    final extra = mixMarkers(title).difference(asked);
    parts.add(asked.isEmpty && extra.isNotEmpty ? l.importDiffVersion(extra.first) : l.importDiffOtherVersion);
  }
  if (secs != null && secs.abs() > 5) {
    parts.add(secs > 0 ? l.importDiffLonger(secs) : l.importDiffShorter(-secs));
  }
  if (secs == null && parts.isEmpty && _unrelated(it.title, c.title)) parts.add(l.importDiffOtherTitle);
  if (parts.isNotEmpty) return (text: parts.join(', '), off: true, same: false);
  return (text: secs == null ? '' : l.importDiffSameLength, off: false, same: secs != null);
}

final _credit = RegExp(r'^(.*?)\s[-–]\s');

bool _unrelated(String wanted, String found) {
  final words = matchKey(wanted).split(' ')..remove('');
  return words.isNotEmpty && !matchKey(found).split(' ').any(words.contains);
}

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
