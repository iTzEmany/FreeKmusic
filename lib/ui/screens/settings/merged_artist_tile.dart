import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/follow_repository.dart' show ArtistProfile;
import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';
import '../../widgets/artist_avatar.dart' show artistMonogram;
import '../../widgets/net_thumbnail.dart';
import '../online/artist_page_sections.dart' show thumbAt;

/// One profile of a merged group: picture (monogram while none), name, «main» or merge date, «Già seguito».
class MergedArtistTile extends StatelessWidget {
  const MergedArtistTile({
    super.key,
    required this.name,
    required this.profile,
    required this.isMain,
    required this.mergedAt,
    required this.onTap,
    this.onSeparate,
    this.separateKey,
  });

  final String name;
  final ArtistProfile? profile;
  final bool isMain;

  /// When it joined the group (ms); null for the main profile.
  final int? mergedAt;
  final VoidCallback onTap;
  final VoidCallback? onSeparate;
  final Key? separateKey;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final parts = [
      if (isMain) l.artistMainProfile,
      if (mergedAt != null)
        l.mergedOnDate(DateFormat.yMMMd(locale).format(DateTime.fromMillisecondsSinceEpoch(mergedAt!))),
      if (profile?.followed ?? false) l.followingAction,
    ];
    // One label for the row (title); picture and subtitle are left out so the tap and «Separa» stay reachable.
    return ListTile(
          minTileHeight: 56,
          leading: ExcludeSemantics(child: NetThumbnail(
            url: thumbAt(context, profile?.thumbUrl, CcDims.rowCover),
            width: CcDims.rowCover,
            height: CcDims.rowCover,
            icon: Icons.person_rounded,
            circle: true,
            placeholderChild: Text(artistMonogram(name), style: Theme.of(context).textTheme.titleSmall),
          )),
          title: Text(name, semanticsLabel: [name, ...parts].join(', ')),
          subtitle: parts.isEmpty
              ? null
              : ExcludeSemantics(child: Wrap(spacing: CcDims.gap8, children: [for (final p in parts) Text(p)])),
          onTap: onTap,
          trailing: onSeparate == null
              ? null
              : TextButton(
                  key: separateKey,
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: onSeparate,
                  child: Text(l.artistSeparate),
                ),
    );
  }
}
