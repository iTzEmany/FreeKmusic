import '../../core/fire_and_log.dart';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/share/share_fragment.dart' show SharedKind, kSharePageUrl;
import '../../l10n/l10n_ext.dart';
import '../../providers/issue_providers.dart' show linkOpenerProvider;
import '../../providers/online_collection_providers.dart' show OnlineCollectionRef;
import '../../services/online/search/shared_text.dart';
import '../screens/online/online_playlist_screen.dart';
import '../screens/online/shared_track_screen.dart';
import '../widgets/show_msg.dart';
import 'shell_nav.dart';

/// A link of the share page (D-702): a list opens its page and a track its own, at once and with no question
/// (nothing is saved until the user taps «Salva» there). A bad link only says so, with a button to the share page: its
/// address is the constant one, never taken from the link.
Future<void> handleSharedPage(BuildContext context, WidgetRef ref, SharedText s) async {
  final l = context.l10n;
  if (s is! SharedCollection || s.fragment.rows.isEmpty) {
    final opener = ref.read(linkOpenerProvider);
    return showMsg(
      context,
      l.shareLinkInvalid,
      action: SnackBarAction(label: l.sharedOpenWebPage, onPressed: () => fireAndLog(opener.open(kSharePageUrl), 'shared open web page')),
    );
  }
  final f = s.fragment;
  final page = f.kind == SharedKind.track
      ? SharedTrackScreen(f)
      : OnlinePlaylistScreen(OnlineCollectionRef.shared(f));
  await ShellNav.openOnTop<void>(context, ref, page);
}
