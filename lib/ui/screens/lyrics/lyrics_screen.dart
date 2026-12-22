import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/player_streams.dart' show currentShadowRowProvider, liveCurrentTrackProvider;
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cover_backdrop.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/panel_shell.dart';
import 'lyrics_panel.dart';

/// [LyricsPanel] as a page, for the card of Now Playing.
class LyricsScreen extends ConsumerWidget {
  const LyricsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    // A streamed track reads and saves on its shadow row (real id).
    final track =
        ref.watch(currentShadowRowProvider) ??
        ref.watch(liveCurrentTrackProvider).value;
    if (track == null) {
      return Scaffold(
        appBar: CcAppBar(title: l.lyrics),
        body: EmptyState(icon: Icons.lyrics_rounded, message: l.nothingPlaying),
      );
    }
    return Scaffold(
      body: CoverBackdrop(
        coverKey: track.coverKey,
        child: SafeArea(
          child: PanelShell(
            docked: true,
            onClose: () => Navigator.maybePop(context),
            child: LyricsPanel(track: track),
          ),
        ),
      ),
    );
  }
}
