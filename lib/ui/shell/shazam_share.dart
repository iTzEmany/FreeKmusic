import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/player_providers.dart';
import '../../providers/shazam_providers.dart';
import '../../providers/nav_providers.dart';
import '../../providers/ui_providers.dart';
import '../../services/online/search/shared_text.dart' show ShazamShare;
import '../widgets/show_msg.dart';
import 'shell_nav.dart';

/// Search › Music (or Podcast) with [query] already typed and run; Music does
/// nothing in the lite build. The one writer of the prefill providers.
void openSearchWith(BuildContext context, WidgetRef ref, String query, {SearchSection section = SearchSection.music}) {
  if (section == SearchSection.music && !ref.read(searchHasMusicProvider)) return;
  final prefill = switch (section) {
    SearchSection.music => searchPrefillProvider,
    SearchSection.podcast => podcastPrefillProvider,
    SearchSection.radio => radioPrefillProvider,
  };
  ref.read(prefill.notifier).set(query);
  ShellNav.showSearch(context, ref, section: section);
}

// A shared title is arbitrary text: keep the snackbar small.
String shortTitle(String t) => t.length <= 80 ? t : '${t.substring(0, 80)}…';

/// A song shared from Shazam: adds it to «Da Shazam» and tells what happened.
Future<void> handleShazamShare(BuildContext context, WidgetRef ref, ShazamShare s) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final r = await ref.read(shazamInboxProvider).add(s);
  if (!messenger.mounted || !context.mounted) return;
  switch (r) {
    case ShazamAdded(:final title, :final online, :final track):
      showMsgOn(
        messenger,
        l.shazamAdded(shortTitle(title)),
        action: SnackBarAction(
          label: l.listenAction,
          onPressed: () => ref.read(playerControllerProvider).playFromSearch(online: online, track: track),
        ),
        persist: true,
      );
    case ShazamDuplicate(:final title):
      showMsgOn(messenger, l.shazamDuplicate(shortTitle(title)));
    case ShazamNotFound():
      showMsgOn(
        messenger,
        l.shazamNotFound(shortTitle(s.title)),
        action: ref.read(searchHasMusicProvider)
            ? SnackBarAction(label: l.searchHint, onPressed: () => openSearchWith(context, ref, '${s.title} ${s.artist}'))
            : null,
        persist: true,
      );
    case ShazamRetry():
      showMsgOn(
        messenger,
        l.shazamOffline,
        action: SnackBarAction(label: l.retry, onPressed: () => handleShazamShare(context, ref, s)),
        persist: true,
      );
  }
}
