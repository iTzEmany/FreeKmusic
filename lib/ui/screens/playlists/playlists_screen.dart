import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../data/repositories/library_entries.dart';
import '../../../data/sort_spec.dart' show ListScreen;
import '../../shell/shell_nav.dart';
import '../../widgets/library_filter_bar.dart' show ChoiceBar;
import '../../widgets/new_playlist_menu.dart';
import '../library/library_list_screen.dart';
import '../smart/smart_playlist_editor.dart';

enum _Which { all, mine, smart }

/// Normal and smart playlists together, the same screen from Home and Libreria.
class PlaylistsScreen extends ConsumerStatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen> {
  _Which _which = _Which.all;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return LibraryListScreen(
      screen: ListScreen.playlists,
      actions: [NewPlaylistMenu(onSmart: () => ShellNav.open<bool>(context, const SmartPlaylistEditor()))],
      filters: ChoiceBar<_Which>(
        label: l.playlistsFilterLabel,
        names: {_Which.all: l.playlistsAll, _Which.mine: l.playlistsMine, _Which.smart: l.playlistsSmart},
        selected: _which,
        onChanged: (w) => setState(() => _which = w),
      ),
      where: _which == _Which.all ? null : (e) => (e is SmartEntry) == (_which == _Which.smart),
    );
  }
}
