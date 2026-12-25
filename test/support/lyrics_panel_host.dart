import 'package:codecore/providers/player_streams.dart' show currentShadowRowProvider, liveCurrentTrackProvider;
import 'package:codecore/ui/screens/lyrics/lyrics_panel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// [LyricsPanel] of the playing track, as the player's sheet gives it.
class LyricsPanelHost extends ConsumerWidget {
  const LyricsPanelHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(currentShadowRowProvider) ?? ref.watch(liveCurrentTrackProvider).value;
    return Scaffold(body: track == null ? const SizedBox.shrink() : LyricsPanel(track: track));
  }
}
