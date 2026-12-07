import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/db/app_database.dart';
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/better_version_providers.dart';
import '../../../../providers/library_check_providers.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/action_catalog.dart';
import '../../../widgets/cc_sheet.dart';
import '../../../widgets/track_art.dart';
import 'check_meta.dart';
import 'check_row_actions.dart';

enum _Menu { edit, search, dismiss, hide, remove }

/// One problem row: cover, title, artist (the path for a file not found), the one action and the ⋮ menu.
/// Every target is at least 48 dp.
class CheckRow extends ConsumerWidget {
  const CheckRow({super.key, required this.section, required this.track});

  final LibraryCheckSection section;
  final Track track;

  String? _primaryLabel(BuildContext context, bool better) {
    final l = context.l10n;
    return switch (section) {
      LibraryCheckSection.nothingFound => l.lcheckRetry,
      LibraryCheckSection.missing => l.lcheckRelocate,
      LibraryCheckSection.lowQuality => better ? l.healthBetterVersion : null,
      LibraryCheckSection.broken || LibraryCheckSection.unavailable => null,
      _ => l.lcheckSearch,
    };
  }

  Future<void> _menu(BuildContext context, WidgetRef ref, CheckActions act) async {
    final l = context.l10n;
    final v = await showCcActionSheet<_Menu>(
      context: context,
      title: track.title,
      groups: [
        [
          if (!section.removable) CcAction(icon: Icons.edit_outlined, label: l.editInfo, value: _Menu.edit),
          if (section != LibraryCheckSection.missing && section != LibraryCheckSection.broken)
            CcAction(icon: Icons.travel_explore_rounded, label: l.searchWeb, value: _Menu.search),
          if (section == LibraryCheckSection.nothingFound)
            CcAction(icon: Icons.check_circle_outline_rounded, label: l.lcheckDismiss, value: _Menu.dismiss),
          if (!section.removable) CcAction(icon: Icons.visibility_off_outlined, label: l.lcheckHide, value: _Menu.hide),
          if (section.removable)
            CcAction(icon: Icons.delete_outline_rounded, label: l.removeFromLibrary, value: _Menu.remove, destructive: true),
        ],
      ],
    );
    if (v == null) return;
    switch (v) {
      case _Menu.edit:
        await act.edit(track);
      case _Menu.search:
        await act.preview(track);
      case _Menu.dismiss:
        await act.dismiss(track);
      case _Menu.hide:
        await act.hide(track);
      case _Menu.remove:
        await act.removeMany(section, [track]);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final act = CheckActions(context, ref);
    final label = _primaryLabel(context, ref.watch(betterVersionAvailableProvider));
    final sub = section == LibraryCheckSection.missing ? track.path : (track.artist ?? l.unknownArtist);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap8, CcDims.gap4, CcDims.gap8),
        child: Row(
          children: [
            ExcludeSemantics(child: TrackArt(track: track, size: 48)),
            const SizedBox(width: CcDims.gap12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted),
                  ),
                ],
              ),
            ),
            if (label != null)
              Semantics(
                button: true,
                label: '$label: ${track.title}',
                excludeSemantics: true,
                onTap: () => act.primary(section, track),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: OutlinedButton(
                    key: ValueKey('check-primary-${track.id}'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48), shape: const StadiumBorder()),
                    onPressed: () => act.primary(section, track),
                    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
            IconButton(
              key: ValueKey('check-more-${track.id}'),
              tooltip: l.moreActions,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(CatalogAction.more.icon),
              onPressed: () => _menu(context, ref, act),
            ),
          ],
        ),
      ),
    );
  }
}
