import '../../../providers/follow_ops.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/db/app_database.dart' show ArtistRelease;
import '../../../data/repositories/release_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/online/ytm_artist.dart';
import '../../../core/releases/release_diff.dart';
import '../../shell/shell_nav.dart';
import '../online/online_album_screen.dart';

/// «Album» / «Singolo».
String releaseKindName(AppLocalizations l, ArtistRelease r) =>
    ReleaseKind.values[r.kind] == ReleaseKind.single ? l.releaseSinglePlain : l.releaseAlbumPlain;

/// The kind inside a sentence: lower case, except where nouns take a capital (German).
String releaseKindInline(AppLocalizations l, ArtistRelease r) =>
    l.localeName.startsWith('de') ? releaseKindName(l, r) : releaseKindName(l, r).toLowerCase();

/// When the app found the release, never a release date (we don't know it):
/// «trovata oggi», «trovata ieri», «trovata 3 giorni fa», then the date.
String releaseFoundLabel(AppLocalizations l, String locale, int firstSeenAt, DateTime now) {
  final seen = DateTime.fromMillisecondsSinceEpoch(firstSeenAt);
  // Calendar days, in UTC so that a DST change does not eat one.
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(seen.year, seen.month, seen.day))
      .inDays;
  if (days <= 0) return l.releaseFoundToday;
  if (days == 1) return l.releaseFoundYesterday;
  if (days < 7) return l.releaseFoundDaysAgo(days);
  final format = seen.year == now.year ? DateFormat.MMMMd(locale) : DateFormat.yMMMMd(locale);
  return l.releaseFoundOn(format.format(seen));
}

/// Opens the album page of [r] and marks it opened (it is no longer new).
void openRelease(BuildContext context, WidgetRef ref, RecentRelease r) {
  final rel = r.release;
  ref.read(followOpsProvider).markReleaseOpened(rel.browseId);
  ShellNav.open<void>(
    context,
    OnlineAlbumScreen(
      browseId: rel.browseId,
      release: YtmRelease(
        browseId: rel.browseId,
        title: rel.title,
        subtitle: '${rel.year ?? ''}',
        thumbnailUrl: rel.thumbUrl,
      ),
    ),
  );
}
